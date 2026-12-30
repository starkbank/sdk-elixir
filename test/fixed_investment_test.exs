defmodule StarkBankTest.FixedInvestment do
  use ExUnit.Case

  alias StarkBank.FixedInvestment
  alias StarkBankTest.Utils.FixedInvestment, as: Fixture

  # a read may rerun up to 3 times on a connect timeout
  @moduletag timeout: 600_000

  @tag :fixed_investment
  test "create fixed investment" do
    {:ok, [investment]} = FixedInvestment.create([Fixture.new_investment(100_000)])
    on_exit(fn -> :ok = Fixture.withdraw_all([investment.id]) end)

    assert is_binary(investment.id)
    assert investment.nominal_amount == 100_000
    assert investment.status in ["processing", "active"]
    assert %DateTime{} = investment.due
    assert %Date{} = investment.start_date
    assert %DateTime{} = investment.created
  end

  @tag :fixed_investment
  test "create fixed investment below minimum" do
    {:error, errors} = FixedInvestment.create([Fixture.new_investment(99_999)])

    assert Fixture.input_error?(errors), "expected an API input error, got #{inspect(errors)}"
  end

  @tag :fixed_investment
  test "query fixed investments after and before" do
    before_date = Date.utc_today()
    after_date = Date.add(before_date, -30)

    {:ok, investments} =
      Fixture.retry_read(fn ->
        Fixture.query_all(&FixedInvestment.query/1, limit: 10, after: after_date, before: before_date)
      end)

    for investment <- investments do
      created = DateTime.to_date(investment.created)
      assert Date.compare(created, Date.add(after_date, -1)) != :lt
      assert Date.compare(created, Date.add(before_date, 2)) != :gt
    end
  end

  @tag :fixed_investment
  test "query fixed investments with status list" do
    status = ["active", "voided"]

    {:ok, investments} =
      Fixture.retry_read(fn ->
        Fixture.query_all(&FixedInvestment.query/1, limit: 10, status: status)
      end)

    for investment <- investments do
      assert investment.status in status
    end
  end

  @tag :fixed_investment
  test "page fixed investments" do
    {:ok, ids} = Fixture.retry_read(fn -> Fixture.page_ids(&FixedInvestment.page/1, 2, limit: 2) end)

    assert length(ids) > 0
    assert ids == Enum.uniq(ids)
  end

  @tag :fixed_investment
  test "get fixed investment" do
    # the sample comes from page/1 so that a failure surfaces here instead of ending an empty stream
    {:ok, pairs} = Fixture.retry_read(&get_listed/0)

    assert length(pairs) > 0

    for {sample, investment} <- pairs do
      assert investment.id == sample.id
      assert %DateTime{} = investment.updated
      assert %Date{} = investment.start_date
    end
  end

  @tag :fixed_investment
  test "get fixed investment with invalid id" do
    {:error, errors} = Fixture.retry_read(fn -> FixedInvestment.get("123") end)

    assert Fixture.input_error?(errors), "expected an API input error, got #{inspect(errors)}"
  end

  @tag :fixed_investment
  @tag timeout: 900_000
  test "patch fixed investment partially" do
    {:ok, investment} = Fixture.create_active(200_000)
    on_exit(fn -> :ok = Fixture.withdraw_all([investment.id]) end)

    {:ok, [patched]} = FixedInvestment.patch([Fixture.withdrawal(investment.id, 100_000)])

    assert patched.id == investment.id
    assert patched.amount == 100_000
    assert patched.status == "active"
  end

  @tag :fixed_investment
  @tag timeout: 900_000
  test "patch fixed investment fully" do
    {:ok, investment} = Fixture.create_active(100_000)

    {:ok, [patched]} = FixedInvestment.patch([Fixture.withdrawal(investment.id, 0)])

    assert patched.id == investment.id
    {:ok, _voided} = Fixture.wait_for_status(investment.id, "voided")
  end

  @tag :fixed_investment
  @tag timeout: 900_000
  test "patch multiple fixed investments fully" do
    {:ok, created} = FixedInvestment.create([Fixture.new_investment(100_000), Fixture.new_investment(100_000)])
    assert length(created) == 2

    ids = Enum.map(created, & &1.id)
    IO.puts("created investments #{inspect(ids)}")
    for id <- ids, do: {:ok, _active} = Fixture.wait_for_status(id, "active")

    {:ok, patched} = FixedInvestment.patch(Enum.map(ids, &Fixture.withdrawal(&1, 0)))

    assert Enum.sort(Enum.map(patched, & &1.id)) == Enum.sort(ids)
    for id <- ids, do: {:ok, _voided} = Fixture.wait_for_status(id, "voided")
  end

  @tag :fixed_investment
  @tag timeout: 900_000
  test "patch fixed investment with remaining amount below minimum" do
    {:ok, investment} = Fixture.create_active(100_000)
    on_exit(fn -> :ok = Fixture.withdraw_all([investment.id]) end)

    {:error, errors} = FixedInvestment.patch([Fixture.withdrawal(investment.id, 50_000)])

    assert Fixture.input_error?(errors), "expected an API input error, got #{inspect(errors)}"
    assert_amount(investment.id, investment.amount)
  end

  @tag :fixed_investment
  @tag timeout: 900_000
  test "patch fixed investment with withdrawn amount below minimum" do
    {:ok, investment} = Fixture.create_active(200_000)
    on_exit(fn -> :ok = Fixture.withdraw_all([investment.id]) end)

    {:error, errors} = FixedInvestment.patch([Fixture.withdrawal(investment.id, investment.amount - 50_000)])

    assert Fixture.input_error?(errors), "expected an API input error, got #{inspect(errors)}"
    assert_amount(investment.id, investment.amount)
  end

  @tag :fixed_investment
  test "patch fixed investment with invalid id" do
    {:error, errors} = FixedInvestment.patch([Fixture.withdrawal("123", 0)])

    assert Fixture.input_error?(errors), "expected an API input error, got #{inspect(errors)}"
  end

  defp get_listed() do
    with {:ok, {_cursor, listed}} <- FixedInvestment.page(limit: 1) do
      Enum.reduce_while(listed, {:ok, []}, fn sample, {:ok, pairs} ->
        case FixedInvestment.get(sample.id) do
          {:ok, investment} -> {:cont, {:ok, [{sample, investment} | pairs]}}
          error -> {:halt, error}
        end
      end)
    end
  end

  # a read after a write test: repeating it cannot duplicate the write, so it may retry on a connect timeout
  defp assert_amount(id, amount) do
    {:ok, investment} = Fixture.retry_read(fn -> FixedInvestment.get(id) end)

    assert investment.amount == amount
  end
end
