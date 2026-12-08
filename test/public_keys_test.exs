defmodule StarkBankTest.PublicKeys do
  use ExUnit.Case

  alias EllipticCurve.Ecdsa
  alias EllipticCurve.PrivateKey
  alias EllipticCurve.PublicKey
  alias EllipticCurve.Signature

  @content "{\"event\": {\"log\": {\"transfer\": {\"status\": \"processing\", \"id\": \"5107489032896512\", \"amount\": 2}, \"errors\": [], \"type\": \"sending\", \"id\": \"5648419829841920\", \"created\": \"2020-04-03T13:20:33.164373+00:00\"}, \"subscription\": \"transfer\", \"id\": \"6234355449987072\", \"created\": \"2020-04-03T13:20:40.784479+00:00\"}}"

  # Only the outgoing request is replaced, by a fake Request module that serves the keys the test
  # puts in its process dictionary: key parsing and signature checks run for real.
  setup do
    Code.compiler_options(ignore_module_conflict: true)

    Code.compile_string(~S"""
    defmodule StarkBank.Utils.Request do
      def fetch(:get, "public-key", options) do
        Process.put(:public_key_queries, Process.get(:public_key_queries, []) ++ [options[:query]])

        contents =
          Process.get(:served_public_keys, [])
          |> Enum.map(fn pem -> %{"content" => pem} end)

        {:ok, StarkBank.Utils.JSON.encode!(%{"publicKeys" => contents})}
      end
    end
    """)

    on_exit(fn ->
      Code.compile_file("lib/utils/request.ex")
      Code.compiler_options(ignore_module_conflict: false)
    end)

    keys = [PrivateKey.generate(), PrivateKey.generate(), PrivateKey.generate()]
    serve(keys)
    %{keys: keys}
  end

  defp serve(private_keys) do
    Process.put(:served_public_keys, Enum.map(private_keys, &public_pem/1))
  end

  defp public_pem(private_key) do
    private_key |> PrivateKey.getPublicKey() |> PublicKey.toPem()
  end

  defp sign(private_key) do
    @content |> Ecdsa.sign(private_key) |> Signature.toBase64()
  end

  defp fetches() do
    length(Process.get(:public_key_queries, []))
  end

  defp parse(signature, cache_pid \\ nil) do
    StarkBank.Event.parse(content: @content, signature: signature, cache_pid: cache_pid)
  end

  defp cached_key(cache_pid) do
    Agent.get(cache_pid, fn map -> Map.get(map, :starkbank_public_key) end)
  end

  @tag :event
  test "accepts a signature made by the second key with one fetch", %{keys: keys} do
    {:ok, {event, _cache_pid}} = parse(sign(Enum.at(keys, 1)))

    assert event.id == "6234355449987072"
    assert fetches() == 1
  end

  @tag :event
  test "asks for ten keys", %{keys: keys} do
    parse(sign(Enum.at(keys, 1)))

    assert Process.get(:public_key_queries) == [%{limit: 10}]
  end

  @tag :event
  test "caches only the newest key", %{keys: keys} do
    {:ok, {_event, cache_pid}} = parse(sign(Enum.at(keys, 1)))

    assert cached_key(cache_pid) == public_pem(Enum.at(keys, 0))
  end

  @tag :event
  test "the newest key verifies from the cache without a fetch", %{keys: keys} do
    {:ok, {_event, cache_pid}} = parse(sign(Enum.at(keys, 0)))
    {:ok, {_event, _cache_pid}} = parse(sign(Enum.at(keys, 0)), cache_pid)

    assert fetches() == 1
  end

  @tag :event
  test "rejects an older key once the API no longer lists it", %{keys: keys} do
    older = Enum.at(keys, 1)
    {:ok, {_event, cache_pid}} = parse(sign(older))
    serve([Enum.at(keys, 0)])

    {:error, [error]} = parse(sign(older), cache_pid)

    assert error.code == "invalidSignature"
  end

  @tag :event
  test "no matching key fetches twice and fails" do
    {:error, [error]} = parse(sign(PrivateKey.generate()))

    assert error.code == "invalidSignature"
    assert fetches() == 2
  end

  @tag :event
  test "an empty key list fails as an invalid signature" do
    serve([])

    {:error, [error]} = parse(sign(PrivateKey.generate()))

    assert error.code == "invalidSignature"
  end

  @tag :corporate_purchase
  test "corporate purchase accepts a signature made by the second key", %{keys: keys} do
    content = "{\"id\": \"5155165527080960\", \"amount\": 1000}"
    signature = content |> Ecdsa.sign(Enum.at(keys, 1)) |> Signature.toBase64()

    {:ok, {purchase, _cache_pid}} = StarkBank.CorporatePurchase.parse(content: content, signature: signature)

    assert purchase.id == "5155165527080960"
  end
end
