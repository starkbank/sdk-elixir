defmodule StarkBank.BoletoCustomer do
  alias __MODULE__, as: BoletoCustomer
  alias StarkBank.Utils.Rest
  alias StarkBank.User.Project
  alias StarkBank.User.Organization
  alias StarkBank.ApiClient
  alias StarkBank.Error

  @moduledoc """
  Groups BoletoCustomer related functions. The payer of your Boletos. A BoletoCustomer is created with the first Boleto issued to a tax ID and updated with the name and address of the next Boletos issued to it. Use its id to create a BoletoLink.
  """

  @doc """
  ## Attributes (return-only):
    - `:id` [string]: unique id of the customer. ex: "5656565656565656"
    - `:name` [string]: payer full name. ex: "Anthony Edward Stark"
    - `:tax_id` [string]: payer tax ID (CPF or CNPJ). ex: "012.345.678-90"
    - `:email` [string]: payer email. ex: "tony@starkindustries.com"
    - `:phone` [string]: payer phone. ex: "+5511999999999"
    - `:tags` [list of strings]: list of strings for tagging
    - `:address` [map]: payer address, with the string keys "streetLine1", "streetLine2", "district", "city", "zipCode" and "stateCode"
    - `:charge_count` [map]: number of Boletos of this customer. Keys: "pending" and "overdue". ex: %{"pending" => 2, "overdue" => 1}
  """
  defstruct [
    :id,
    :name,
    :tax_id,
    :email,
    :phone,
    :tags,
    :address,
    :charge_count
  ]

  @type t() :: %__MODULE__{}

  @doc """
  Receive a single BoletoCustomer struct by passing its id

  ## Parameters (required):
    - `id` [string]: struct unique id. ex: "5656565656565656"

  ## Options:
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - BoletoCustomer struct with updated attributes
  """
  @spec get(binary, user: Project.t() | Organization.t() | ApiClient.t() | nil) :: {:ok, BoletoCustomer.t()} | {:error, [%Error{}]}
  def get(id, options \\ []) do
    Rest.get_id(resource(), id, options)
  end

  @doc """
  Same as get(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec get!(binary, user: Project.t() | Organization.t() | ApiClient.t() | nil) :: BoletoCustomer.t()
  def get!(id, options \\ []) do
    Rest.get_id!(resource(), id, options)
  end

  @doc """
  Receive a stream of BoletoCustomer structs from the Stark Bank API

  ## Options:
    - `:limit` [integer, default nil]: maximum number of structs to be retrieved. Unlimited if nil. ex: 35
    - `:tax_id` [string, default nil]: filter for the customer tax ID. ex: "012.345.678-90"
    - `:tags` [list of strings, default nil]: tags to filter retrieved structs. ex: ["tony", "stark"]
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - stream of BoletoCustomer structs with updated attributes
  """
  @spec query(
          limit: integer,
          tax_id: binary,
          tags: [binary],
          user: Project.t() | Organization.t() | ApiClient.t()
        ) ::
          ({:cont, {:ok, [BoletoCustomer.t()]}}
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
          tax_id: binary,
          tags: [binary],
          user: Project.t() | Organization.t() | ApiClient.t()
        ) ::
          ({:cont, [BoletoCustomer.t()]} | {:halt, any} | {:suspend, any}, any -> any)
  def query!(options \\ []) do
    Rest.get_list!(resource(), options)
  end

  @doc """
  Receive a list of up to 100 BoletoCustomer structs and the cursor to the next page.
  Use this function instead of query if you want to manually page your requests.

  ## Options:
    - `:cursor` [string, default nil]: cursor returned on the previous page function call
    - `:limit` [integer, default nil]: maximum number of structs to be retrieved, from 1 to 100. ex: 35
    - `:tax_id` [string, default nil]: filter for the customer tax ID. ex: "012.345.678-90"
    - `:tags` [list of strings, default nil]: tags to filter retrieved structs. ex: ["tony", "stark"]
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - list of BoletoCustomer structs with updated attributes and cursor to retrieve the next page of BoletoCustomer objects
  """
  @spec page(
          cursor: binary,
          limit: integer,
          tax_id: binary,
          tags: [binary],
          user: Project.t() | Organization.t() | ApiClient.t()
        ) ::
          {:ok, {binary, [BoletoCustomer.t()]}} | {:error, [%Error{}]}
  def page(options \\ []) do
    Rest.get_page(resource(), options)
  end

  @doc """
  Same as page(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec page!(
          cursor: binary,
          limit: integer,
          tax_id: binary,
          tags: [binary],
          user: Project.t() | Organization.t() | ApiClient.t()
        ) ::
          {binary, [BoletoCustomer.t()]}
  def page!(options \\ []) do
    Rest.get_page!(resource(), options)
  end

  @doc false
  def resource() do
    {
      "BoletoCustomer",
      &resource_maker/1
    }
  end

  @doc false
  def resource_maker(json) do
    %BoletoCustomer{
      id: json[:id],
      name: json[:name],
      tax_id: json[:tax_id],
      email: json[:email],
      phone: json[:phone],
      tags: json[:tags],
      address: json[:address],
      charge_count: json[:charge_count]
    }
  end
end
