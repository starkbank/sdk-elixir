defmodule StarkBank.Event do
  alias __MODULE__, as: Event
  alias EllipticCurve.Signature
  alias EllipticCurve.PublicKey
  alias EllipticCurve.Ecdsa
  alias StarkBank.Utils.Rest
  alias StarkBank.Utils.Check
  alias StarkBank.Utils.JSON
  alias StarkBank.Utils.API
  alias StarkBank.User.Project
  alias StarkBank.User.Organization
  alias StarkBank.ApiClient
  alias StarkBank.Error
  alias StarkBank.Utils.Request
  alias StarkBank.Boleto.Log, as: BoletoLog
  alias StarkBank.Invoice.Log, as: InvoiceLog
  alias StarkBank.Transfer.Log, as: TransferLog
  alias StarkBank.BrcodePayment.Log, as: BrcodePaymentLog
  alias StarkBank.BoletoPayment.Log, as: BoletoPaymentLog
  alias StarkBank.UtilityPayment.Log, as: UtilityPaymentLog
  alias StarkBank.TaxPayment.Log, as: TaxPaymentLog
  alias StarkBank.DarfPayment.Log, as: DarfPaymentLog
  alias StarkBank.Deposit.Log, as: DepositLog

  @moduledoc """
  Groups Webhook-Event related functions
  """

  @doc """
  An Event is the notification received from the subscription to the Webhook.
  Events cannot be created, but may be retrieved from the Stark Bank API to
  list all generated updates on entities.

  ## Attributes:
    - `:id` [string]: unique id returned when the event is created. ex: "5656565656565656"
    - `:log` [Log]: a Log struct from one the subscription services (Transfer.Log, Boleto.Log, BoletoPayment.log, UtilityPayment.Log or TaxPayment.Log)
    - `:created` [DateTime]: creation datetime for the notification event. ex: ~U[2020-03-26 19:32:35.418698Z]
    - `:is_delivered` [bool]: true if the event has been successfully delivered to the user url. ex: false
    - `:subscription` [string]: service that triggered this event. ex: "transfer", "utility-payment"
    - `workspace_id` [string]: ID of the Workspace that generated this event. Mostly used when multiple Workspaces have Webhooks registered to the same endpoint. ex: "4545454545454545"
  """
  defstruct [:id, :log, :created, :is_delivered, :subscription, :workspace_id]

  @type t() :: %__MODULE__{}

  @doc """
  Receive a single notification Event struct previously created in the Stark Bank API by passing its id

  ## Parameters (required):
    - `id` [string]: struct unique id. ex: "5656565656565656"

  ## Options:
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - Event struct with updated attributes
  """
  @spec get(binary, user: Project.t() | Organization.t() | ApiClient.t() | nil) :: {:ok, Event.t()} | {:error, [%Error{}]}
  def get(id, options \\ []) do
    Rest.get_id(resource(), id, options)
  end

  @doc """
  Same as get(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec get!(binary, user: Project.t() | Organization.t() | ApiClient.t() | nil) :: Event.t()
  def get!(id, options \\ []) do
    Rest.get_id!(resource(), id, options)
  end

  @doc """
  Receive a stream of notification Event structs previously created in the Stark Bank API

  ## Options:
    - `:limit` [integer, default nil]: maximum number of structs to be retrieved. Unlimited if nil. ex: 35
    - `:after` [Date or string, default nil]: date filter for structs created only after specified date. ex: ~D[2020-03-25]
    - `:before` [Date or string, default nil]: date filter for structs created only before specified date. ex: ~D[2020-03-25]
    - `:is_delivered` [bool, default nil]: filter successfully delivered events. ex: true or false
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - stream of Event structs with updated attributes
  """
  @spec query(
          limit: integer,
          after: Date.t() | binary,
          before: Date.t() | binary,
          is_delivered: boolean,
          user: Project.t() | Organization.t() | ApiClient.t()
        ) ::
          ({:cont, {:ok, [Event.t()]}}
           | {:error, [Error.t()]}
           | {:halt, any}
           | {:suspend, any},
           any ->
             any)
  def query(options \\ []) do
    Rest.get_list(resource(), options)
  end

  @doc """
  Same as query(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec query!(
          limit: integer,
          after: Date.t() | binary,
          before: Date.t() | binary,
          is_delivered: boolean,
          user: Project.t() | Organization.t() | ApiClient.t()
        ) ::
          ({:cont, [Event.t()]} | {:halt, any} | {:suspend, any}, any -> any)
  def query!(options \\ []) do
    Rest.get_list!(resource(), options)
  end

  @doc """
  Receive a list of up to 100 Event objects previously created in the Stark Bank API and the cursor to the next page. 
  Use this function instead of query if you want to manually page your requests.

  ## Options:
    - `:cursor` [string, default nil]: cursor returned on the previous page function call
    - `:limit` [integer, default nil]: maximum number of structs to be retrieved. Unlimited if nil. ex: 35
    - `:after` [Date or string, default nil]: date filter for structs created only after specified date. ex: ~D[2020-03-25]
    - `:before` [Date or string, default nil]: date filter for structs created only before specified date. ex: ~D[2020-03-25]
    - `:is_delivered` [bool, default nil]: filter successfully delivered events. ex: true or false
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - list of Event structs with updated attributes and cursor to retrieve the next page of Event objects
  """
  @spec page(
          cursor: binary,
          limit: integer,
          after: Date.t() | binary,
          before: Date.t() | binary,
          is_delivered: boolean,
          user: Project.t() | Organization.t() | ApiClient.t()
          ) :: 
            {:ok, {binary, [Event.t()]}} | {:error, [%Error{}]} 
  def page(options \\ []) do
    Rest.get_page(resource(), options)
  end

  @doc """
  Same as page(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec page!(
          cursor: binary,
          limit: integer,
          after: Date.t() | binary,
          before: Date.t() | binary,
          is_delivered: boolean,
          user: Project.t() | Organization.t() | ApiClient.t()
          ) :: 
            [Event.t()]
  def page!(options \\ []) do
    Rest.get_page!(resource(), options)
  end

  @doc """
  Delete a notification Event entity previously created in the Stark Bank API. This action cannot be undone.

  ## Parameters (required):
    - `id` [string]: Event unique id. ex: "5656565656565656"

  ## Options:
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - deleted Event struct
  """
  @spec delete(binary, user: Project.t() | Organization.t() | ApiClient.t() | nil) :: {:ok, Event.t()} | {:error, [%Error{}]}
  def delete(id, options \\ []) do
    Rest.delete_id(resource(), id, options)
  end

  @doc """
  Same as delete(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec delete!(binary, user: Project.t() | Organization.t() | ApiClient.t() | nil) :: Event.t()
  def delete!(id, options \\ []) do
    Rest.delete_id!(resource(), id, options)
  end

  @doc """
  Update notification Event by passing id.
    If is_delivered is true, the event will no longer be returned on queries with is_delivered=false.

  ## Parameters (required):
    - `id` [list of strings]: Event unique ids. ex: "5656565656565656"
    - `:is_delivered` [bool]: If true and event hasn't been delivered already, event will be set as delivered. ex: true

  ## Parameters (optional):
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - target Event with updated attributes
  """
  @spec update(binary, is_delivered: bool, user: Project.t() | Organization.t() | ApiClient.t() | nil) ::
          {:ok, Event.t()} | {:error, [%Error{}]}
  def update(id, parameters \\ []) do
    Rest.patch_id(resource(), id, parameters |> Check.enforced_keys([:is_delivered]) |> Enum.into(%{}))
  end

  @doc """
  Same as update(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec update!(binary, is_delivered: bool, user: Project.t() | Organization.t() | ApiClient.t() | nil) :: Event.t()
  def update!(id, parameters \\ []) do
    Rest.patch_id!(resource(), id, parameters |> Check.enforced_keys([:is_delivered]) |> Enum.into(%{}))
  end

  @doc """
  Create a single Event struct received from event listening at subscribed user endpoint.
  If the provided digital signature does not check out with the StarkBank public key, an "invalidSignature"
  error will be returned.

  ## Parameters (required):
    - `content` [string]: response content from request received at user endpoint (not parsed)
    - `signature` [string]: base-64 digital signature received at response header "digital-signature"

  ## Parameters (optional):
    - `cache_pid` [PID, default nil]: PID of the process that holds the public key cache, returned on previous parses. If not provided, a new cache process will be generated.
    - `user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - Event struct with updated attributes
    - Cache PID that holds the Stark Bank public key in order to avoid unnecessary requests to the API on future parses
  """
  @spec parse(
          content: binary,
          signature: binary,
          cache_pid: PID,
          user: Project.t() | Organization.t() | ApiClient.t()
        ) ::
          {:ok, {Event.t(), binary}} | {:error, [Error.t()]}
  def parse(parameters) do
    %{content: content, signature: signature, cache_pid: cache_pid, user: user} =
      Enum.into(
        parameters |> Check.enforced_keys([:content, :signature]),
        %{cache_pid: nil, user: nil}
      )

    parse(user, content, signature, cache_pid)
  end

  @doc """
  Same as parse(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec parse!(
          content: binary,
          signature: binary,
          cache_pid: PID,
          user: Project.t() | Organization.t() | ApiClient.t()
        ) ::
          {Event.t(), any}
  def parse!(parameters) do
    case parse(parameters) do
      {:ok, {event, cache_pid_}} -> {event, cache_pid_}
      {:error, errors} -> raise API.errors_to_string(errors)
    end
  end

  defp parse(user, content, signature, cache_pid) when is_nil(cache_pid) do
    with_new_cache(fn new_cache_pid -> parse(user, content, signature, new_cache_pid) end)
  end

  defp parse(user, content, signature, cache_pid) do
    case verify_signature(user, content, signature, cache_pid) do
      {:ok, true} -> {:ok, {content |> parse_content, cache_pid}}
      {:ok, false} -> {:error, [invalid_signature_error()]}
      {:error, errors} -> {:error, errors}
    end
  end

  # A new cache nobody owns (error result or exception) is stopped; unlinked first so a trapping caller gets no :EXIT.
  defp with_new_cache(fun) do
    {:ok, cache_pid} = Agent.start_link(fn -> %{} end)

    try do
      fun.(cache_pid) |> stop_cache_on_error(cache_pid)
    catch
      kind, reason ->
        stop_cache(cache_pid)
        :erlang.raise(kind, reason, __STACKTRACE__)
    end
  end

  defp stop_cache_on_error({:error, _errors} = error, cache_pid) do
    stop_cache(cache_pid)
    error
  end

  defp stop_cache_on_error(result, _cache_pid), do: result

  defp stop_cache(cache_pid) do
    Process.unlink(cache_pid)

    # A dead Agent must not hide the original exception with a :noproc exit.
    try do
      Agent.stop(cache_pid)
    catch
      :exit, _reason -> :ok
    end
  end

  defp parse_content(content) do
    API.from_api_json(
      JSON.decode!(content)["event"],
      &resource_maker/1
    )
  end

  defp invalid_signature_error() do
    %Error{
      code: "invalidSignature",
      message: "The provided signature and content do not match the Stark Bank public key"
    }
  end

  # A missing signature is refused like a malformed one, before any request.
  defp verify_signature(user, content, signature_base_64, cache_pid) do
    case parse_signature(signature_base_64) do
      {:ok, signature} -> verify_with_keys(user, content, signature, cache_pid)
      :error -> {:error, [%Error{code: "invalidSignature", message: "The provided signature is not valid"}]}
    end
  end

  defp verify_with_keys(user, content, signature, cache_pid) do
    case cached_key_valid?(content, signature, cache_pid) do
      true -> {:ok, true}
      false -> verify_with_listed_keys(user, content, signature, cache_pid)
    end
  end

  defp cached_key_valid?(content, signature, cache_pid) do
    case get_public_key(cache_pid) do
      nil -> false
      pem -> signature_valid?(content, signature, pem)
    end
  end

  defp verify_with_listed_keys(user, content, signature, cache_pid) do
    case fetch_public_keys(user, cache_pid) do
      {:ok, public_keys} -> {:ok, Enum.any?(public_keys, &signature_valid?(content, signature, &1))}
      {:error, errors} -> {:error, errors}
    end
  end

  defp signature_valid?(content, signature, pem) do
    case parse_public_key(pem) do
      {:ok, public_key} -> Ecdsa.verify?(content, signature, public_key)
      :error -> false
    end
  end

  defp usable_public_key?(pem) do
    parse_public_key(pem) != :error
  end

  # starkbank_ecdsa signals malformed DER with a throw or one of these exceptions, depending on the bytes.
  defp parse_signature(base_64) do
    {:ok, Signature.fromBase64!(base_64)}
  rescue
    _error in [RuntimeError, ArgumentError, FunctionClauseError, MatchError, CaseClauseError, SystemLimitError] -> :error
  catch
    :throw, _reason -> :error
  end

  # Same failures as parse_signature/1. P-256 keys are readable but never verify a Stark signature: unusable.
  defp parse_public_key(pem) do
    case PublicKey.fromPem!(pem) do
      %{curve: %{name: :secp256k1}} = public_key -> {:ok, public_key}
      _other_curve -> :error
    end
  rescue
    _error in [RuntimeError, ArgumentError, FunctionClauseError, MatchError, CaseClauseError, SystemLimitError] -> :error
  catch
    :throw, _reason -> :error
  end

  # Only the first usable key is cached and a list without one empties the cache, so an older key is trusted
  # only while /public-key lists it. A failed request keeps the cache.
  defp fetch_public_keys(user, cache_pid) do
    case Request.fetch(:get, "public-key", query: %{limit: 10}, user: user) do
      {:ok, response} -> response |> extract_public_keys(cache_pid)
      {:error, errors} -> {:error, errors}
    end
  end

  defp extract_public_keys(response, cache_pid) do
    case Jason.decode(response) do
      {:ok, %{"publicKeys" => listed}} when is_list(listed) ->
        public_keys = Enum.map(listed, &public_key_content/1)
        update_public_key(cache_pid, Enum.find(public_keys, &usable_public_key?/1))
        {:ok, public_keys}

      _unexpected ->
        {:error,
         [
           %Error{
             code: "unknownError",
             message: "Unexpected response from /public-key"
           }
         ]}
    end
  end

  defp public_key_content(%{"content" => content}), do: content

  defp public_key_content(_item), do: nil

  defp get_public_key(cache_pid) do
    Agent.get(cache_pid, fn map -> Map.get(map, :starkbank_public_key) end)
  end

  defp update_public_key(cache_pid, public_key) do
    Agent.update(cache_pid, fn map -> Map.put(map, :starkbank_public_key, public_key) end)
    cache_pid
  end

  defp resource() do
    {
      "Event",
      &resource_maker/1
    }
  end

  defp resource_maker(json) do
    %Event{
      id: json[:id],
      log: parse_log_json(json[:log], json[:subscription]),
      created: json[:created] |> Check.datetime(),
      is_delivered: json[:is_delivered],
      subscription: json[:subscription],
      workspace_id: json[:workspace_id]
    }
  end

  defp parse_log_json(log, subscription) do
    log |> API.from_api_json(log_maker_by_subscription(subscription))
  rescue
    CaseClauseError -> log
  end

  defp log_maker_by_subscription(subscription) do
    case subscription do
      "transfer" -> &TransferLog.resource_maker/1
      "invoice" -> &InvoiceLog.resource_maker/1
      "boleto" -> &BoletoLog.resource_maker/1
      "brcode-payment" -> &BrcodePaymentLog.resource_maker/1
      "boleto-payment" -> &BoletoPaymentLog.resource_maker/1
      "utility-payment" -> &UtilityPaymentLog.resource_maker/1
      "tax-payment" -> &TaxPaymentLog.resource_maker/1
      "darf-payment" -> &DarfPaymentLog.resource_maker/1
      "deposit" -> &DepositLog.resource_maker/1
    end
  end
end
