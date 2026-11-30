defmodule StarkBankTest.Utils.FixedInvestment do
  alias StarkBank.FixedInvestment

  @max_polls 24
  @poll_interval 5_000
  @max_read_attempts 3

  def new_investment(amount) do
    %FixedInvestment{amount: amount, type: "deposit", tags: ["elixir-sdk", "test"]}
  end

  def withdrawal(id, remaining_amount) do
    %{id: id, amount: remaining_amount}
  end

  # codes the SDK builds itself mean the API never answered: 500 or a body that is not an error list
  def input_error?([_ | _] = errors) do
    Enum.all?(errors, fn error -> error.code not in ["unknownError", "internalServerError"] end)
  end

  def input_error?(_errors), do: false

  # Request.fetch pattern-matches the :httpc reply, so a connection that fails
  # crashes the process with {:badmatch, {:error, {:failed_connect, [..., {:inet, [:inet], reason}]}}}
  # (the exit reason is the Erlang error, not a MatchError struct).
  # :httpc has no connect deadline by default, so a connection that never opens ends with the
  # OS error (:etimedout) and, if a deadline is ever set, with :timeout. Both are retryable
  # because the fixture only reruns reads. Refused connections, DNS failures, TLS alerts,
  # 400 and 500 are not.
  def timeout?({:crashed, reason}), do: timeout?(reason)
  def timeout?({{:badmatch, term}, _stacktrace}), do: timeout?(term)
  def timeout?({:error, reason}), do: timeout?(reason)
  def timeout?({:failed_connect, details}), do: Enum.any?(details, &connect_timeout?/1)
  def timeout?(:timeout), do: true
  def timeout?(_reason), do: false

  # Reads have no side effects, so a timeout only means running them again. The callback returns
  # :ok, {:ok, value} or {:error, reason} instead of asserting, so a timeout stays retryable
  # and the test asserts on the final result. It runs in its own process because query/1
  # streams from a linked task: a timeout there kills the caller instead of raising in it.
  # Tests that create or patch never go through here, since repeating them could duplicate a write.
  def retry_read(read, attempt \\ 1) do
    result = isolated(read)

    case attempt < @max_read_attempts and timeout?(result) do
      true ->
        IO.puts("sandbox timeout, retrying (attempt #{attempt} of #{@max_read_attempts})")
        retry_read(read, attempt + 1)

      false ->
        result
    end
  end

  # Investments change status asynchronously, ~25s in sandbox for both "active" and "voided";
  # the limit counts polls instead of wall-clock time so one stalled connection does not
  # use up the whole wait.
  def wait_for_status(id, status, fetch \\ &FixedInvestment.get/1, poll_interval \\ @poll_interval) do
    poll(id, status, fetch, poll_interval, @max_polls)
  end

  def create_active(amount) do
    with {:ok, [created]} <- FixedInvestment.create([new_investment(amount)]) do
      wait_for_status(created.id, "active")
    end
  end

  # the stream yields {:ok, struct} and {:error, errors} elements; a failure is returned like page/1 does
  def query_all(query, options) do
    elements = query.(options) |> Enum.to_list()

    case Enum.find(elements, &match?({:error, _}, &1)) do
      nil -> {:ok, Enum.map(elements, fn {:ok, element} -> element end)}
      error -> error
    end
  end

  def page_ids(_page, 0, _options), do: {:ok, []}

  def page_ids(page, pages, options) do
    with {:ok, {cursor, entities}} <- page.(options),
         {:ok, next_ids} <- next_page_ids(page, pages - 1, cursor, options) do
      {:ok, Enum.map(entities, & &1.id) ++ next_ids}
    end
  end

  defp next_page_ids(_page, _pages, cursor, _options) when cursor in [nil, ""], do: {:ok, []}

  defp next_page_ids(page, pages, cursor, options) do
    page_ids(page, pages, Keyword.put(options, :cursor, cursor))
  end

  defp poll(id, status, _fetch, _poll_interval, 0) do
    {:error, "investment #{id} did not reach #{status} in #{@max_polls} polls"}
  end

  defp poll(id, status, fetch, poll_interval, polls_left) do
    case isolated(fn -> fetch.(id) end) do
      {:ok, %{status: ^status} = investment} ->
        {:ok, investment}

      {:ok, _investment} ->
        wait_and_poll(id, status, fetch, poll_interval, polls_left)

      result ->
        case timeout?(result) do
          true -> wait_and_poll(id, status, fetch, poll_interval, polls_left)
          false -> result
        end
    end
  end

  defp wait_and_poll(id, status, fetch, poll_interval, polls_left) do
    Process.sleep(poll_interval)
    poll(id, status, fetch, poll_interval, polls_left - 1)
  end

  defp connect_timeout?({:inet, _, reason}), do: reason in [:timeout, :etimedout]
  defp connect_timeout?(_detail), do: false

  defp isolated(fun) do
    parent = self()
    {pid, reference} = spawn_monitor(fn -> send(parent, {self(), fun.()}) end)

    receive do
      {^pid, result} ->
        Process.demonitor(reference, [:flush])
        result

      {:DOWN, ^reference, :process, ^pid, reason} ->
        {:error, {:crashed, reason}}
    end
  end
end
