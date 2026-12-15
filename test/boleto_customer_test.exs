defmodule StarkBankTest.BoletoCustomer do
  use ExUnit.Case

  alias StarkBankTest.Boleto, as: BoletoTest

  @tag :boleto_customer
  test "query boleto customer" do
    tax_id = create_customer_tax_id()
    customers = StarkBank.BoletoCustomer.query!(tax_id: tax_id, limit: 10) |> Enum.take(10)
    assert length(customers) == 1
    customer = hd(customers)
    assert customer.tax_id == tax_id
    assert customer.id != nil and customer.id != ""
  end

  @tag :boleto_customer
  test "page boleto customer" do
    {:ok, {cursor, first}} = StarkBank.BoletoCustomer.page(limit: 2)
    {:ok, {_cursor, second}} = StarkBank.BoletoCustomer.page(limit: 2, cursor: cursor)
    ids = Enum.map(first ++ second, & &1.id)
    assert length(first) == 2
    assert length(ids) == length(Enum.uniq(ids))
  end

  @tag :boleto_customer
  test "get boleto customer" do
    queried = StarkBank.BoletoCustomer.query!(limit: 1) |> Enum.take(1) |> hd()
    {:ok, customer} = StarkBank.BoletoCustomer.get(queried.id)
    assert customer.id == queried.id
    assert customer.name == queried.name
    assert customer.tax_id == queried.tax_id
  end

  @tag :boleto_customer
  test "get boleto customer invalid" do
    {:error, errors} = StarkBank.BoletoCustomer.get("0")
    assert Enum.any?(errors, fn error -> error.code == "invalidCustomer" end)
  end

  @tag :boleto_customer
  test "get! boleto customer invalid" do
    assert_raise RuntimeError, ~r/invalidCustomer/, fn -> StarkBank.BoletoCustomer.get!("0") end
  end

  def create_customer_tax_id() do
    StarkBank.Boleto.create!([BoletoTest.example_boleto()]) |> hd() |> Map.get(:tax_id)
  end
end
