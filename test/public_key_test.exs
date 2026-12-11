defmodule StarkBankTest.PublicKey do
  use ExUnit.Case

  @tag :public_key
  test "query public_key" do
    {:ok, public_keys} = StarkBank.PublicKey.query() |> Enum.to_list() |> collect_ok()

    assert length(public_keys) >= 1

    Enum.each(public_keys, fn public_key ->
      assert String.contains?(public_key.content, "BEGIN PUBLIC KEY")
      assert %DateTime{} = public_key.created
    end)

    created_list = Enum.map(public_keys, & &1.created)
    assert created_list == Enum.sort(created_list, &(DateTime.compare(&1, &2) != :lt))
  end

  @tag :public_key
  test "query! public_key with limit" do
    [first | _] = StarkBank.PublicKey.query!() |> Enum.to_list()
    limited = StarkBank.PublicKey.query!(limit: 1) |> Enum.to_list()

    assert length(limited) == 1
    assert hd(limited).content == first.content
  end

  @tag :public_key
  test "query public_key with invalid limit" do
    assert [{:error, [%StarkBank.Error{code: "invalidLimit"}]}] =
             StarkBank.PublicKey.query(limit: 150) |> Enum.to_list()
  end

  @tag :public_key
  test "query! public_key with invalid limit" do
    assert_raise RuntimeError, fn -> StarkBank.PublicKey.query!(limit: 150) |> Enum.to_list() end
  end

  @tag :public_key
  test "page public_key with invalid limit" do
    assert {:error, [%StarkBank.Error{code: "invalidLimit"}]} = StarkBank.PublicKey.page(limit: 150)
    assert_raise RuntimeError, fn -> StarkBank.PublicKey.page!(limit: 150) end
  end

  @tag :public_key
  test "page public_key" do
    contents =
      Enum.reduce_while(1..2, {nil, []}, fn _page_number, {cursor, seen} ->
        {:ok, {next_cursor, public_keys}} = StarkBank.PublicKey.page(limit: 1, cursor: cursor)
        page_contents = Enum.map(public_keys, & &1.content)

        assert length(page_contents) == 1
        assert Enum.all?(page_contents, &(&1 not in seen))

        continue_paging(next_cursor, seen ++ page_contents)
      end)
      |> elem(1)

    assert length(contents) == length(Enum.uniq(contents))
  end

  defp continue_paging(cursor, seen) when cursor in [nil, ""], do: {:halt, {nil, seen}}
  defp continue_paging(cursor, seen), do: {:cont, {cursor, seen}}

  defp collect_ok(results) do
    case Enum.find(results, &match?({:error, _}, &1)) do
      nil -> {:ok, Enum.map(results, fn {:ok, entity} -> entity end)}
      error -> error
    end
  end
end
