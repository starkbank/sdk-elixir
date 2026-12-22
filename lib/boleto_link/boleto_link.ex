defmodule StarkBank.BoletoLink do
  alias __MODULE__, as: BoletoLink
  alias StarkBank.Utils.API
  alias StarkBank.Utils.JSON
  alias StarkBank.Utils.Request
  alias StarkBank.User.Project
  alias StarkBank.User.Organization
  alias StarkBank.ApiClient
  alias StarkBank.Error

  @moduledoc """
  Groups BoletoLink related functions. A BoletoLink is the page where a payer sees all of their Boletos. It never expires and cannot be revoked, so send it only to the payer.
  """

  @doc """
  The BoletoLink is created by the 'create' function, from the id of a BoletoCustomer.

  ## Attributes (return-only):
    - `:id` [string]: unique id of the link, 32 lowercase hex characters. ex: "0a1b2c3d4e5f60718293a4b5c6d7e8f9"
    - `:url` [string]: URL of the payer page. ex: "https://my-workspace.sandbox.starkbank.com/boletolink/0a1b2c3d4e5f60718293a4b5c6d7e8f9"
  """
  defstruct [
    :id,
    :url
  ]

  @type t() :: %__MODULE__{}

  @doc """
  Create the BoletoLink of a BoletoCustomer. Calling it again for the same customer returns the same link.

  ## Parameters (required):
    - `customer_id` [string]: id of the BoletoCustomer. ex: "5656565656565656"

  ## Options:
    - `:emails` [list of strings, default nil]: emails that receive the link, each time this function is called. Any invalid email fails the whole call. ex: ["tony@starkindustries.com"]
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - BoletoLink struct with updated attributes
  """
  @spec create(binary, emails: [binary], user: Project.t() | Organization.t() | ApiClient.t() | nil) ::
          {:ok, BoletoLink.t()} | {:error, [Error.t()]}
  def create(customer_id, options \\ []) do
    case Request.fetch(
      :post,
      "boleto-link",
      payload: payload(customer_id, options[:emails]),
      user: options[:user]
    ) do
      {:ok, response} -> {:ok, JSON.decode!(response)["sharedlink"] |> API.from_api_json(&resource_maker/1)}
      {:error, errors} -> {:error, errors}
    end
  end

  @doc """
  Same as create(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec create!(binary, emails: [binary], user: Project.t() | Organization.t() | ApiClient.t() | nil) :: BoletoLink.t()
  def create!(customer_id, options \\ []) do
    case create(customer_id, options) do
      {:ok, link} -> link
      {:error, errors} -> raise API.errors_to_string(errors)
    end
  end

  # The emails key is left out when no email is given.
  @doc false
  def payload(customer_id, emails) when emails in [nil, []] do
    %{customerId: customer_id}
  end

  def payload(customer_id, emails) do
    %{customerId: customer_id, emails: emails}
  end

  @doc false
  def resource_maker(json) do
    %BoletoLink{
      id: json[:id],
      url: json[:url]
    }
  end
end
