defmodule StarkBankTest.WebhookEvent do
  use ExUnit.Case

  @content "{\"event\": {\"attempt\": 0, \"created\": \"2026-12-18T19:51:53.538191+00:00\", \"delivered\": null, \"deliveredTo\": [], \"dependencyId\": null, \"id\": \"4674945324417024\", \"log\": {\"authentication\": \"\", \"created\": \"2026-12-18T19:50:20.462731+00:00\", \"errors\": [], \"id\": \"5865910508191744\", \"invoice\": {\"amount\": 12591, \"brcode\": \"00020101021226890014br.gov.bcb.pix2567brcode-h.sandbox.starkinfra.com/v2/7162a22bb40142a8a2b7f96a889e0b735204000053039865802BR5925Empresa Mock 20018183 Ltd6009Sao Paulo62070503***6304D97C\", \"created\": \"2026-12-18T19:50:20.457191+00:00\", \"descriptions\": [], \"discountAmount\": 0, \"discounts\": [], \"displayDescription\": \"\", \"due\": \"2026-12-20T19:50:20.073155+00:00\", \"expiration\": 1, \"fee\": 0, \"fine\": 0.0, \"fineAmount\": 0, \"id\": \"4740010601349120\", \"interest\": 0.0, \"interestAmount\": 0, \"link\": \"https://starkv2.sandbox.starkbank.com/invoicelink/7162a22bb40142a8a2b7f96a889e0b73\", \"metadata\": {}, \"name\": \"Sim\", \"nominalAmount\": 12591, \"pdf\": \"https://sandbox.api.starkbank.com/v2/invoice/7162a22bb40142a8a2b7f96a889e0b73.pdf\", \"reversalDisplayDescription\": \"\", \"rules\": [], \"splits\": [], \"status\": \"created\", \"tags\": [], \"taxId\": \"883.444.530-97\", \"transactionIds\": [], \"updated\": \"2026-12-18T19:50:24.635742+00:00\"}, \"type\": \"created\"}, \"nextAttemptTime\": \"2026-12-18T19:51:53.538191+00:00\", \"subscription\": \"invoice\", \"workspaceId\": \"6341320293482496\"}}"
  @signature "MEUCIEswQEcczGFzK6GUYodbxPnI9/7NhTWNImlCzxw40b5TAiEA+6Qhkcd1JhSHMAaCSIdPRL6sUb7V1gu/Y1pwKzMus5A="
  @bad_signature "MEUCIQDOpo1j+V40DNZK2URL2786UQK/8mDXon9ayEd8U0/l7AIgYXtIZJBTs8zCRR3vmted6Ehz/qfw1GRut/eYyvf1yOk="
  @malformed_signature "something is definitely wrong"

  @tag :event
  test "get, update and delete webhook event" do
    {:ok, query_event} =
      StarkBank.Event.query(limit: 1)
      |> Enum.take(1)
      |> hd

    {:ok, get_event} = StarkBank.Event.get(query_event.id)
    {:ok, delivered_event} = StarkBank.Event.update(get_event.id, is_delivered: true)
    {:ok, delete_event} = StarkBank.Event.delete(delivered_event.id)
    assert !is_nil(delete_event.id)
  end

  @tag :event
  test "get!, update! and delete! webhook event" do
    query_event =
      StarkBank.Event.query!(limit: 1, is_delivered: false)
      |> Enum.take(1)
      |> hd

    get_event = StarkBank.Event.get!(query_event.id)
    assert !get_event.is_delivered
    delivered_event = StarkBank.Event.update!(get_event.id, is_delivered: true)
    assert delivered_event.is_delivered
    delete_event = StarkBank.Event.delete!(delivered_event.id)
    assert !is_nil(delete_event.id)
  end

  @tag :event
  test "query and attempt" do
    for event <- StarkBank.Event.query!(limit: 2, is_delivered: false) |> Enum.take(2) do
      {:ok, query_attempt} =
        StarkBank.Event.Attempt.query(event_ids: [event.id], limit: 1)
        |> Enum.take(1)
        |> hd
      {:ok, get_attempt} = StarkBank.Event.Attempt.get(query_attempt.id)
      assert get_attempt.id == query_attempt.id
    end
  end

  @tag :event
  test "query! and attempt!" do
    for event <- StarkBank.Event.query!(limit: 2, is_delivered: false) |> Enum.take(2) do
      query_attempt =
        StarkBank.Event.Attempt.query!(event_ids: [event.id], limit: 1)
        |> Enum.take(1)
        |> hd
      get_attempt = StarkBank.Event.Attempt.get!(query_attempt.id)
      assert get_attempt.id == query_attempt.id
    end
  end

  @tag :event
  test "page event attempt" do
    {:ok, ids} = StarkBankTest.Utils.Page.get(&StarkBank.Event.Attempt.page/1, 2, limit: 5)
    assert length(ids) == 10
  end

  @tag :event
  test "page! event attempt" do
    ids = StarkBankTest.Utils.Page.get!(&StarkBank.Event.Attempt.page!/1, 2, limit: 5)
    assert length(ids) == 10
  end

  @tag :event
  test "page event" do
    {:ok, ids} = StarkBankTest.Utils.Page.get(&StarkBank.Event.page/1, 2, limit: 5)
    assert length(ids) == 10
  end

  @tag :event
  test "page! event" do
    ids = StarkBankTest.Utils.Page.get!(&StarkBank.Event.page!/1, 2, limit: 5)
    assert length(ids) == 10
  end

  @tag :event
  test "query webhook event" do
    StarkBank.Event.query(limit: 5)
    |> Enum.take(5)
    |> (fn list -> assert length(list) <= 5 end).()
  end

  @tag :event
  test "query! webhook event" do
    StarkBank.Event.query!(limit: 5)
    |> Enum.take(5)
    |> (fn list -> assert length(list) <= 5 end).()
  end

  @tag :event
  test "parse webhook event" do
    {:ok, {_event, cache_pid_1}} =
      StarkBank.Event.parse(
        content: @content,
        signature: @signature
      )

    {:ok, {event, cache_pid_2}} =
      StarkBank.Event.parse(
        content: @content,
        signature: @signature,
        cache_pid: cache_pid_1
      )

    assert Agent.get(cache_pid_1, fn map -> Map.get(map, :starkbank_public_key) end) ==
             Agent.get(cache_pid_2, fn map -> Map.get(map, :starkbank_public_key) end)

    assert !is_nil(event.log)
  end

  @tag :event
  test "parse! webhook event" do
    {_event, cache_pid_1} =
      StarkBank.Event.parse!(
        content: @content,
        signature: @signature
      )

    {event, cache_pid_2} =
      StarkBank.Event.parse!(
        content: @content,
        signature: @signature,
        cache_pid: cache_pid_1
      )

    assert Agent.get(cache_pid_1, fn map -> Map.get(map, :starkbank_public_key) end) ==
             Agent.get(cache_pid_2, fn map -> Map.get(map, :starkbank_public_key) end)

    assert !is_nil(event.log)
  end

  @tag :event
  test "parse webhook event with invalid signature" do
    {:error, [error]} =
      StarkBank.Event.parse(
        content: @content,
        signature: @bad_signature
      )

    assert error.code == "invalidSignature"
  end

  @tag :event
  test "parse webhook event with malformed signature" do
    {:error, [error]} =
      StarkBank.Event.parse(
        content: @content,
        signature: @malformed_signature
      )

    assert error.code == "invalidSignature"
  end
end
