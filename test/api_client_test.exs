defmodule StarkBankTest.ApiClient do
  use ExUnit.Case

  alias EllipticCurve.Ecdsa
  alias EllipticCurve.PublicKey
  alias EllipticCurve.Signature
  alias StarkBank.Utils.Check

  @user_keys [:project, :organization, :api_client]

  setup do
    configs = Enum.map(@user_keys, &{&1, Application.fetch_env(:starkbank, &1)})
    on_exit(fn -> Enum.each(configs, &restore_config/1) end)

    {private_key, public_key} = StarkBank.Key.create()
    %{parameters: [environment: :sandbox, id: "5656565656565656", private_key: private_key], public_key: public_key}
  end

  @tag :api_client
  test "access id without workspace", %{parameters: parameters} do
    for workspace <- [[], [workspace_id: nil], [workspace_id: ""]] do
      api_client = StarkBank.api_client(parameters ++ workspace)

      assert api_client.__struct__ == StarkBank.ApiClient
      assert api_client.access_id == "api-client/5656565656565656"
    end
  end

  @tag :api_client
  test "access id with workspace", %{parameters: parameters} do
    api_client = StarkBank.api_client(parameters ++ [workspace_id: "4848484848484848"])

    assert api_client.__struct__ == StarkBank.ApiClient
    assert api_client.access_id == "api-client/5656565656565656/workspace/4848484848484848"
  end

  @tag :api_client
  test "replace workspace", %{parameters: parameters} do
    api_client = StarkBank.api_client(parameters ++ [workspace_id: "4848484848484848"])

    replaced = api_client |> StarkBank.ApiClient.replace("4949494949494949")

    assert replaced == %{
      api_client
      | workspace_id: "4949494949494949",
        access_id: "api-client/5656565656565656/workspace/4949494949494949"
    }
    assert StarkBank.ApiClient.replace(api_client, "").access_id == "api-client/5656565656565656"
    assert api_client == StarkBank.api_client(parameters ++ [workspace_id: "4848484848484848"])
  end

  @tag :api_client
  test "request with api client as user", %{parameters: parameters, public_key: public_key} do
    stub_http()
    api_client = StarkBank.api_client(parameters ++ [workspace_id: "4848484848484848"])

    assert {:ok, %StarkBank.Balance{amount: 200}} = StarkBank.Balance.get(user: api_client)

    assert_signed_request("api-client/5656565656565656/workspace/4848484848484848", public_key)
  end

  @tag :api_client
  test "request with api client as default user", %{parameters: parameters, public_key: public_key} do
    stub_http()
    put_users(api_client: parameters)

    assert {:ok, %StarkBank.Balance{amount: 200}} = StarkBank.Balance.get()

    assert_signed_request("api-client/5656565656565656", public_key)
  end

  @tag :api_client
  test "project and organization come before api client as default user", %{parameters: parameters} do
    put_users(project: parameters, api_client: parameters)
    assert Check.user(nil).access_id == "project/5656565656565656"

    put_users(organization: parameters, api_client: parameters)
    assert Check.user(nil).access_id == "organization/5656565656565656"

    put_users(api_client: parameters)
    assert Check.user(nil).access_id == "api-client/5656565656565656"
  end

  @tag :api_client
  test "no default user", %{parameters: parameters} do
    put_users(api_client: parameters)
    assert Check.user(nil).access_id == "api-client/5656565656565656"

    put_users([])

    assert_raise RuntimeError, "no default user was located in configs and no user was passed in the request", fn ->
      Check.user(nil)
    end
  end

  @tag :api_client
  test "invalid parameters", %{parameters: parameters} do
    for key <- [:environment, :id, :private_key] do
      assert_same_error(Keyword.delete(parameters, key), "the following parameters are missing: #{key}")
    end

    assert_same_error(
      Keyword.put(parameters, :private_key, "invalid"),
      "private_key must be valid secp256k1 ECDSA string in pem format"
    )
  end

  defp assert_same_error(parameters, message) do
    assert_raise RuntimeError, message, fn -> StarkBank.organization(parameters) end
    assert_raise RuntimeError, message, fn -> StarkBank.api_client(parameters) end
  end

  defp assert_signed_request(access_id, public_key) do
    assert_received {:request, headers}
    headers = Map.new(headers, fn {name, value} -> {to_string(name), to_string(value)} end)

    assert headers["Access-Id"] == access_id
    assert Ecdsa.verify?(
      "#{access_id}:#{headers["Access-Time"]}:",
      Signature.fromBase64!(headers["Access-Signature"]),
      PublicKey.fromPem!(public_key)
    )
  end

  defp put_users(users) do
    Enum.each(@user_keys, &Application.delete_env(:starkbank, &1))
    Enum.each(users, fn {key, parameters} -> Application.put_env(:starkbank, key, parameters) end)
  end

  defp restore_config({key, {:ok, parameters}}), do: Application.put_env(:starkbank, key, parameters)
  defp restore_config({key, :error}), do: Application.delete_env(:starkbank, key)

  # Only the :httpc call is replaced; headers and signature are built by the real code.
  defp stub_http() do
    source = File.read!("lib/utils/request.ex")
    stubbed_source = String.replace(source, ":httpc.request(", "StarkBankTest.ApiClient.request(")
    assert stubbed_source != source

    Application.put_env(:starkbank, :api_client_test_pid, self())
    Code.compiler_options(ignore_module_conflict: true)

    on_exit(fn ->
      Application.delete_env(:starkbank, :api_client_test_pid)
      Code.compile_file("lib/utils/request.ex")
      Code.compiler_options(ignore_module_conflict: false)
    end)

    Code.compile_string(stubbed_source)
  end

  # The SDK sends list requests from another process, so the headers go to the test process as a message.
  def request(:get, {_url, headers}, [], []) do
    send(Application.fetch_env!(:starkbank, :api_client_test_pid), {:request, headers})

    {:ok, {{'HTTP/1.1', 200, 'OK'}, [], '{"balances": [{"id": "1", "amount": 200, "currency": "BRL"}]}'}}
  end
end
