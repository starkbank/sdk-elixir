defmodule StarkBankTest.BoletoLink do
  use ExUnit.Case

  @tag :boleto_link
  test "create boleto link" do
    {:ok, link} = StarkBank.BoletoLink.create(customer_id())
    assert link.id =~ ~r/^[0-9a-f]{32}$/
    assert String.ends_with?(link.url, "/boletolink/" <> link.id)
  end

  @tag :boleto_link
  test "create boleto link twice" do
    id = customer_id()
    {:ok, first} = StarkBank.BoletoLink.create(id)
    {:ok, second} = StarkBank.BoletoLink.create(id)
    assert first.id == second.id
    assert first.url == second.url
  end

  @tag :boleto_link
  test "create boleto link invalid customer" do
    {:error, errors} = StarkBank.BoletoLink.create("0")
    assert Enum.any?(errors, fn error -> error.code == "invalidCustomer" end)
  end

  @tag :boleto_link
  test "create! boleto link invalid customer" do
    assert_raise RuntimeError, ~r/invalidCustomer/, fn -> StarkBank.BoletoLink.create!("0") end
  end

  @tag :boleto_link
  test "create boleto link invalid email" do
    {:error, errors} = StarkBank.BoletoLink.create(customer_id(), emails: ["not-an-email"])
    assert Enum.any?(errors, fn error -> error.code == "invalidEmail" end)
  end

  @tag :boleto_link
  test "create boleto link without emails sends no emails key" do
    assert StarkBank.BoletoLink.payload("1", nil) == %{customerId: "1"}
    assert StarkBank.BoletoLink.payload("1", []) == %{customerId: "1"}
    assert StarkBank.BoletoLink.payload("1", ["a@b.com"]) == %{customerId: "1", emails: ["a@b.com"]}
  end

  defp customer_id() do
    tax_id = StarkBank.Boleto.create!([StarkBankTest.Boleto.example_boleto()]) |> hd() |> Map.get(:tax_id)
    StarkBank.BoletoCustomer.query!(tax_id: tax_id, limit: 1) |> Enum.take(1) |> hd() |> Map.get(:id)
  end
end
