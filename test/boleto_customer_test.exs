defmodule StarkBankTest.BoletoCustomer do
  use ExUnit.Case

  @tag :boleto_customer
  test "query boleto customer" do
    first = StarkBank.BoletoCustomer.query!(limit: 1) |> Enum.take(1) |> hd()
    customers = StarkBank.BoletoCustomer.query!(tax_id: first.tax_id, limit: 10) |> Enum.take(10)
    assert Enum.all?(customers, fn customer -> customer.tax_id == first.tax_id end)
    assert first.id in Enum.map(customers, & &1.id)
  end

  @tag :boleto_customer
  test "page boleto customer" do
    first_customer = StarkBank.BoletoCustomer.query!(limit: 1) |> Enum.take(1) |> hd()
    {:ok, {_cursor, filtered}} = StarkBank.BoletoCustomer.page(tax_id: first_customer.tax_id, limit: 10)
    assert Enum.all?(filtered, fn customer -> customer.tax_id == first_customer.tax_id end)
    assert first_customer.id in Enum.map(filtered, & &1.id)
    {:ok, {cursor, first}} = StarkBank.BoletoCustomer.page(limit: 2)
    {:ok, {_cursor, second}} = StarkBank.BoletoCustomer.page(limit: 2, cursor: cursor)
    ids = Enum.map(first ++ second, & &1.id)
    assert length(ids) == length(Enum.uniq(ids))
  end

  @tag :boleto_customer
  test "get boleto customer" do
    queried = StarkBank.BoletoCustomer.query!(limit: 1) |> Enum.take(1) |> hd()
    {:ok, customer} = StarkBank.BoletoCustomer.get(queried.id)
    assert customer.id == queried.id
    assert customer.name == queried.name
    assert customer.tax_id == queried.tax_id
    assert customer.charge_count != nil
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
end
