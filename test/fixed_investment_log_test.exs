defmodule StarkBankTest.FixedInvestmentLog do
  use ExUnit.Case

  alias StarkBank.FixedInvestment
  alias StarkBankTest.Utils.FixedInvestment, as: Fixture

  # a read may rerun up to 3 times on a connect timeout
  @moduletag timeout: 600_000

  @tag :fixed_investment_log
  test "query fixed investment logs by investment ids" do
    {:ok, {investment_ids, logs}} = Fixture.retry_read(&query_by_investment_ids/0)

    assert length(investment_ids) > 0
    assert length(logs) > 0

    for log <- logs do
      assert %FixedInvestment{} = log.investment
      assert log.investment.id in investment_ids
      assert %DateTime{} = log.created
    end
  end

  @tag :fixed_investment_log
  test "query fixed investment logs with withdrawn amounts" do
    {:ok, logs} =
      Fixture.retry_read(fn -> Fixture.query_all(&FixedInvestment.Log.query/1, limit: 100) end)

    case Enum.find(logs, fn log -> log.type == "withdrawn" end) do
      nil ->
        IO.puts("no withdrawn log in the last 100 logs, skipping")

      log ->
        taxes = (log.taxes || []) |> Enum.map(fn tax -> tax["amount"] end) |> Enum.sum()
        assert log.transaction_id != nil
        assert log.transaction_amount == log.withdrawn_invested_amount + log.yield_amount - taxes
    end
  end

  @tag :fixed_investment_log
  test "page fixed investment logs" do
    {:ok, ids} = Fixture.retry_read(fn -> Fixture.page_ids(&FixedInvestment.Log.page/1, 2, limit: 2) end)

    assert length(ids) > 0
    assert ids == Enum.uniq(ids)
  end

  @tag :fixed_investment_log
  test "get fixed investment log" do
    # the sample comes from page/1 so that a failure surfaces here instead of ending an empty stream
    {:ok, pairs} = Fixture.retry_read(&get_listed/0)

    assert length(pairs) > 0

    for {sample, log} <- pairs do
      assert log.id == sample.id
      assert %FixedInvestment{} = log.investment
    end
  end

  @tag :fixed_investment_log
  test "get fixed investment log with invalid id" do
    {:error, errors} = Fixture.retry_read(fn -> FixedInvestment.Log.get("123") end)

    assert Fixture.input_error?(errors), "expected an API input error, got #{inspect(errors)}"
  end

  defp query_by_investment_ids() do
    with {:ok, {_cursor, listed}} <- FixedInvestment.Log.page(limit: 10),
         investment_ids = listed |> Enum.map(fn log -> log.investment.id end) |> Enum.uniq(),
         {:ok, logs} <-
           Fixture.query_all(&FixedInvestment.Log.query/1, limit: 50, investment_ids: investment_ids) do
      {:ok, {investment_ids, logs}}
    end
  end

  defp get_listed() do
    with {:ok, {_cursor, listed}} <- FixedInvestment.Log.page(limit: 1) do
      Enum.reduce_while(listed, {:ok, []}, fn sample, {:ok, pairs} ->
        case FixedInvestment.Log.get(sample.id) do
          {:ok, log} -> {:cont, {:ok, [{sample, log} | pairs]}}
          error -> {:halt, error}
        end
      end)
    end
  end
end
