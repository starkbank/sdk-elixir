defmodule StarkBank.PublicKey do
    alias __MODULE__, as: PublicKey
    alias StarkBank.Utils.API
    alias StarkBank.Utils.Check
    alias StarkBank.Utils.JSON
    alias StarkBank.Utils.Request
    alias StarkBank.User.Project
    alias StarkBank.User.Organization
    alias StarkBank.ApiClient
    alias StarkBank.Error

    @moduledoc """
    Groups PublicKey related functions
    """

    @doc """
    The PublicKey struct contains a public key used by Stark Bank to sign its responses, such as webhook messages.
    Use it to verify that a message really came from Stark Bank. The most recent PublicKey is the one currently
    in use by the API; older ones can be used to verify older messages.

    ## Attributes (return-only):
      - `:content` [string]: PEM-encoded public key content. ex: "-----BEGIN PUBLIC KEY-----\\nMFYwEAYHKoZIzj0CAQYFK4EEAAoDQgAE...\\n-----END PUBLIC KEY-----"
      - `:created` [DateTime]: creation datetime for the PublicKey. ex: ~U[2020-03-10 10:30:00.000000Z]
    """
    defstruct [:content, :created]

    @type t() :: %__MODULE__{}

    @doc """
    Receive a stream of PublicKey structs, ordered by creation date from newest to oldest

    ## Options:
      - `:limit` [integer, default nil]: maximum number of structs to be retrieved. It must be an integer between 1 and 100. Unlimited if nil. ex: 1
      - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

    ## Return:
      - stream of PublicKey structs with updated attributes
    """
    @spec query(
            limit: integer,
            user: Project.t() | Organization.t() | ApiClient.t()
          ) ::
            ({:cont, {:ok, [PublicKey.t()]}}
             | {:error, [Error.t()]}
             | {:halt, any}
             | {:suspend, any},
             any ->
               any)
    def query(options \\ []) do
        Stream.resource(
            fn -> {:next, nil} end,
            fn
                :done -> {:halt, :done}
                {:next, cursor} -> next_query_state(options, cursor)
            end,
            fn _state -> nil end
        )
    end

    @doc """
    Same as query(), but it will unwrap the error tuple and raise in case of errors.
    """
    @spec query!(
            limit: integer,
            user: Project.t() | Organization.t() | ApiClient.t()
          ) ::
            ({:cont, [PublicKey.t()]} | {:halt, any} | {:suspend, any}, any -> any)
    def query!(options \\ []) do
        query(options)
        |> Stream.map(fn
            {:ok, public_key} -> public_key
            {:error, errors} -> raise API.errors_to_string(errors)
        end)
    end

    @doc """
    Receive a list of up to 100 PublicKey structs, ordered by creation date from newest to oldest,
    and the cursor to the next page. Use this function instead of query if you want to manually page your requests.

    ## Options:
      - `:cursor` [string, default nil]: cursor returned on the previous page function call
      - `:limit` [integer, default nil]: maximum number of structs to be retrieved. It must be an integer between 1 and 100. ex: 50
      - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

    ## Return:
      - list of PublicKey structs with updated attributes and cursor to retrieve the next page of PublicKey objects
    """
    @spec page(
            cursor: binary,
            limit: integer,
            user: Project.t() | Organization.t() | ApiClient.t()
          ) ::
            {:ok, {binary, [PublicKey.t()]}} | {:error, [%Error{}]}
    def page(options \\ []) do
        # Rest.get_page can't be used: it derives the list key from the resource name's last word ("keys"),
        # but this endpoint returns "public_keys"
        case Request.fetch(
            :get,
            "public-key",
            query: %{cursor: options[:cursor], limit: options[:limit]},
            user: options[:user]
        ) do
            {:ok, response} -> {:ok, parse_page(response)}
            {:error, errors} -> {:error, errors}
        end
    end

    @doc """
    Same as page(), but it will unwrap the error tuple and raise in case of errors.
    """
    @spec page!(
            cursor: binary,
            limit: integer,
            user: Project.t() | Organization.t() | ApiClient.t()
          ) ::
            {binary, [PublicKey.t()]}
    def page!(options \\ []) do
        case page(options) do
            {:ok, result} -> result
            {:error, errors} -> raise API.errors_to_string(errors)
        end
    end

    defp next_query_state(options, cursor) do
        case page(Keyword.put(options, :cursor, cursor)) do
            {:error, errors} -> {[{:error, errors}], :done}
            {:ok, {next_cursor, public_keys}} -> {Enum.map(public_keys, &({:ok, &1})), next_state(options, next_cursor)}
        end
    end

    # A given limit means a single request; otherwise follow the cursor until it is null or empty
    defp next_state(options, cursor) do
        cond do
            options[:limit] -> :done
            cursor in [nil, ""] -> :done
            true -> {:next, cursor}
        end
    end

    defp parse_page(response) do
        json = JSON.decode!(response)
        {
            json["cursor"],
            Enum.map(json["publicKeys"], fn public_key_json -> API.from_api_json(public_key_json, &resource_maker/1) end)
        }
    end

    @doc false
    def resource_maker(json) do
        %PublicKey{
            content: json[:content],
            created: json[:created] |> Check.datetime()
        }
    end
end
