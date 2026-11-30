defmodule StarkBankTest.FixedInvestmentPosition do
  use ExUnit.Case

  alias StarkBank.FixedInvestment
  alias StarkBank.FixedInvestment.Position
  alias StarkBankTest.Utils.FixedInvestment, as: Fixture

  # a read may rerun up to 3 times on a connect timeout
  @moduletag timeout: 600_000

  @tag :fixed_investment_position
  test "position of the last 30 days" do
    before_date = Date.utc_today()
    after_date = Date.add(before_date, -30)

    {:ok, position} =
      Fixture.retry_read(fn -> FixedInvestment.position(after: after_date, before: before_date) end)

    assert %Position{} = position

    for amount <- [
          position.initial_nominal_amount,
          position.deposited_amount,
          position.withdrawn_amount,
          position.yield_amount,
          position.final_nominal_amount,
          position.ir_preview,
          position.regressive_and_fee_preview
        ] do
      assert is_integer(amount)
    end
  end

  @tag :fixed_investment_position
  test "position with string dates" do
    before_date = Date.utc_today()
    after_date = Date.add(before_date, -1)

    {:ok, position} =
      Fixture.retry_read(fn ->
        FixedInvestment.position(after: Date.to_string(after_date), before: Date.to_string(before_date))
      end)

    assert %Position{} = position
  end

  # fails before any request, so it needs no sandbox access
  @tag :fixed_investment_position_local
  test "position without after or before" do
    for options <- [[], [after: ~D[2026-11-26]], [before: ~D[2026-11-26]]] do
      assert {:error, [%StarkBank.Error{code: "inputError"}]} = FixedInvestment.position(options)
      assert_raise RuntimeError, ~r/inputError/, fn -> FixedInvestment.position!(options) end
    end
  end

  # fails before any request, so it needs no sandbox access
  @tag :fixed_investment_position_local
  test "position with a malformed date" do
    for options <- [[after: "26/11/2026", before: "2026-11-27"], [after: "2026-11-26", before: "2026-13-01"]] do
      assert {:error, [%StarkBank.Error{code: "inputError"}]} = FixedInvestment.position(options)
      assert_raise RuntimeError, ~r/inputError/, fn -> FixedInvestment.position!(options) end
    end
  end
end
