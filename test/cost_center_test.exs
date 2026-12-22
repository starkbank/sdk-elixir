defmodule StarkBankTest.CostCenter do
  use ExUnit.Case

  @tag :cost_center
  test "create, get and delete cost_center" do
    {:ok, created} = StarkBank.CostCenter.create(example_params())
    on_exit(fn -> StarkBank.CostCenter.delete(created.id) end)
    assert not is_nil(created.id)
    assert created.policy.allowed_tax_ids == ["20.018.183/0001-80"]
    assert created.rules |> hd() |> Map.get(:eligibles) |> hd() |> Map.get(:id) == project_id()
    assert created.users |> hd() |> Map.get(:id) == project_id()
    assert created.self_approval == false

    {:ok, center} = StarkBank.CostCenter.get(created.id, expand: ["emailBoxes"])
    assert center.id == created.id
    assert center.name == created.name
    assert %StarkBank.CostCenter.Policy{} = center.policy
    assert [%StarkBank.CostCenter.Rule{eligibles: [%StarkBank.CostCenter.Eligible{}]}] = center.rules

    {:ok, deleted} = StarkBank.CostCenter.delete(created.id)
    assert deleted.id == created.id

    {:error, errors} = StarkBank.CostCenter.get(created.id)
    assert Enum.any?(errors, fn error -> error.code == "invalidCostCenter" end)
  end

  @tag :cost_center
  test "create!, get! and delete! cost_center" do
    created = StarkBank.CostCenter.create!(example_params())
    on_exit(fn -> StarkBank.CostCenter.delete(created.id) end)
    center = StarkBank.CostCenter.get!(created.id)
    assert center.id == created.id
    deleted = StarkBank.CostCenter.delete!(created.id)
    assert deleted.id == created.id
  end

  @tag :cost_center
  test "create cost_center with plain maps" do
    center =
      create_center(
        users: [%{id: project_id(), type: "project", permissions: ["view"]}],
        rules: [
          %{
            name: "Default",
            amount_trigger: 1,
            approvals_required: 1,
            eligibles: [%{id: project_id(), type: "project"}]
          }
        ],
        self_approval: true
      )

    assert is_nil(center.policy)
    assert center.self_approval == true
    assert [%StarkBank.CostCenter.User{}] = center.users
  end

  @tag :cost_center
  test "create cost_center with plain map policy" do
    center = create_center(policy: %{"paymentTypes" => ["transfer"]})
    assert center.policy.payment_types == ["transfer"]
  end

  @tag :cost_center
  test "update cost_center" do
    center = create_center()
    name = center.name <> "-updated"

    {:ok, updated} =
      StarkBank.CostCenter.update(
        center.id,
        name: name,
        policy: %StarkBank.CostCenter.Policy{payment_types: ["transfer", "boleto-payment"]}
      )

    assert updated.name == name
    assert updated.policy.payment_types == ["transfer", "boleto-payment"]
    assert updated.policy.allowed_tax_ids == []
    assert length(updated.rules) == 1

    {:ok, cleared} =
      StarkBank.CostCenter.update(
        center.id,
        policy: %StarkBank.CostCenter.Policy{
          payment_types: [],
          allowed_tax_ids: [],
          allowed_pix_keys: [],
          allowed_accounts: []
        }
      )

    assert cleared.policy.payment_types == []

    example = example_params()
    {:ok, replaced} = StarkBank.CostCenter.update(center.id, users: example[:users], rules: example[:rules])
    assert replaced.users |> hd() |> Map.get(:id) == project_id()
  end

  @tag :cost_center
  test "update! cost_center" do
    center = create_center()
    updated = StarkBank.CostCenter.update!(center.id, self_approval: true)
    assert updated.self_approval == true
  end

  @tag :cost_center
  test "update cost_center without parameters" do
    center = create_center()
    {:error, errors} = StarkBank.CostCenter.update(center.id)
    assert Enum.any?(errors, fn error -> error.code == "invalidJson" end)
  end

  @tag :cost_center
  test "create cost_center with invalid name" do
    result = StarkBank.CostCenter.create(example_params() |> Keyword.put(:name, "Invalid Name"))
    cleanup_if_created(result)
    {:error, errors} = result
    assert Enum.any?(errors, fn error -> error.code == "invalidName" end)
  end

  @tag :cost_center
  test "create cost_center with duplicate name" do
    center = create_center()
    result = StarkBank.CostCenter.create(example_params() |> Keyword.put(:name, center.name))
    cleanup_if_created(result)
    {:error, errors} = result
    assert Enum.any?(errors, fn error -> error.code == "invalidCostCenter" end)
  end

  @tag :cost_center
  test "create cost_center without required parameters" do
    assert_raise RuntimeError, fn -> StarkBank.CostCenter.create(name: "#sdk-test-missing") end
  end

  @tag :cost_center
  test "query cost_center ids and limit" do
    center = create_center()

    ids =
      StarkBank.CostCenter.query(ids: [center.id])
      |> Enum.map(fn {:ok, found} -> found.id end)

    assert ids == [center.id]

    StarkBank.CostCenter.query(limit: 5)
    |> Enum.take(10)
    |> (fn list -> assert length(list) in 1..5 end).()
  end

  @tag :cost_center
  test "query! cost_center ids" do
    center = create_center()
    ids = StarkBank.CostCenter.query!(ids: [center.id]) |> Enum.map(fn found -> found.id end)
    assert ids == [center.id]
  end

  @tag :cost_center
  test "query cost_center search" do
    center = create_center()

    ids =
      StarkBank.CostCenter.query(search: center.name)
      |> Enum.map(fn {:ok, found} -> found.id end)

    assert center.id in ids
  end

  @tag :cost_center
  test "page cost_center" do
    for _ <- 1..3, do: create_center()

    {:ok, {cursor, centers}} = StarkBank.CostCenter.page(limit: 2)
    assert length(centers) == 2
    assert not is_nil(cursor)

    ids = Enum.map(centers, fn center -> center.id end)
    {:ok, {_cursor, next_centers}} = StarkBank.CostCenter.page(limit: 2, cursor: cursor)
    assert Enum.all?(next_centers, fn center -> center.id not in ids end)
  end

  @tag :cost_center
  test "page! cost_center" do
    create_center()
    {_cursor, centers} = StarkBank.CostCenter.page!(limit: 1)
    assert length(centers) == 1
  end

  # Creates a center and schedules its deletion, even if the test fails.
  defp create_center(overrides \\ []) do
    center = StarkBank.CostCenter.create!(Keyword.merge(example_params(), overrides))
    on_exit(fn -> StarkBank.CostCenter.delete(center.id) end)
    center
  end

  # Guards against a create that unexpectedly succeeds in a test that expects an error.
  defp cleanup_if_created({:ok, center}), do: on_exit(fn -> StarkBank.CostCenter.delete(center.id) end)
  defp cleanup_if_created(_), do: :ok

  defp example_params() do
    suffix = :crypto.strong_rand_bytes(6) |> Base.encode16(case: :lower)

    [
      name: "#sdk-test-" <> suffix,
      self_approval: false,
      users: [
        %StarkBank.CostCenter.User{id: project_id(), type: "project", permissions: ["view", "request"]}
      ],
      rules: [
        %StarkBank.CostCenter.Rule{
          name: "Default",
          amount_trigger: 1,
          approvals_required: 1,
          eligibles: [%StarkBank.CostCenter.Eligible{id: project_id(), type: "project"}]
        }
      ],
      policy: %StarkBank.CostCenter.Policy{
        payment_types: ["transfer", "brcode-payment"],
        allowed_tax_ids: ["20018183000180"]
      }
    ]
  end

  defp project_id(), do: System.fetch_env!("SANDBOX_ID")
end
