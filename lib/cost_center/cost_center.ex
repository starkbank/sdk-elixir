defmodule StarkBank.CostCenter do
  alias __MODULE__, as: CostCenter
  alias StarkBank.CostCenter.Policy
  alias StarkBank.CostCenter.Rule
  alias StarkBank.CostCenter.User, as: CostCenterUser
  alias StarkBank.Utils.Rest
  alias StarkBank.Utils.Check
  alias StarkBank.User.Project
  alias StarkBank.User.Organization
  alias StarkBank.ApiClient
  alias StarkBank.Error

  @moduledoc """
  Groups CostCenter related functions
  """

  @doc """
  CostCenters group the PaymentRequests of your Workspace. Each cost center defines who can view and create
  requests in it, the approval rules every request must satisfy before it is paid, and an optional policy
  restricting which payment types and receivers are allowed.
  Approving, denying and scheduling payment requests is done exclusively in the Web Banking, so every payment
  goes through a manual check before it is sent.

  ## Parameters (required):
    - `:name` [string]: cost center name, unique in the Workspace. Must start with "#" and have only lowercase letters and numbers, with words separated by "-" or "_". ex: "#marketing"
    - `:users` [list of CostCenter.User structs or maps]: entities with access to the cost center and their permissions. ex: [%StarkBank.CostCenter.User{id: "5656565656565656", type: "member", permissions: ["view", "request"]}]
    - `:rules` [list of CostCenter.Rule structs or maps]: approval rules. At least one rule must have amount_trigger=1. ex: [%StarkBank.CostCenter.Rule{name: "Default", amount_trigger: 1, approvals_required: 1, eligibles: [%StarkBank.CostCenter.Eligible{id: "5656565656565656", type: "member"}]}]
    - `:self_approval` [bool]: whether the entity that created a payment request can also approve it. When false, make sure each rule has enough other eligibles. ex: false

  ## Parameters (optional):
    - `:policy` [CostCenter.Policy struct or map, default nil]: restrictions on the payment types and receivers allowed in the cost center. ex: %StarkBank.CostCenter.Policy{payment_types: ["transfer"]}. A policy passed as a map must use the API's camelCase string keys (e.g. %{"paymentTypes" => ["transfer"]}), as maps are sent as they are.

  ## Attributes (return-only):
    - `:id` [string, default nil]: unique id returned when the cost center is created. ex: "5656565656565656"
    - `:email_boxes` [list of maps, default nil]: email boxes bound to the cost center. Only returned when "emailBoxes" is passed in the expand option, and on create and update responses.
    - `:badge_count` [integer, default nil]: number of payment requests in the cost center awaiting an action from the user making the call. ex: 0
    - `:created` [DateTime, default nil]: creation datetime for the cost center. ex: ~U[2020-03-26 19:32:35.418698Z]
    - `:updated` [DateTime, default nil]: latest update datetime for the cost center. ex: ~U[2020-03-26 19:32:35.418698Z]
  """
  @enforce_keys [
    :name,
    :users,
    :rules,
    :self_approval
  ]
  defstruct [
    :name,
    :users,
    :rules,
    :self_approval,
    :policy,
    :id,
    :email_boxes,
    :badge_count,
    :created,
    :updated
  ]

  @type t() :: %__MODULE__{}

  @doc """
  Send a single CostCenter for creation in the Stark Bank API

  ## Parameters (required):
    - `:name` [string]: cost center name, unique in the Workspace. Must start with "#" and have only lowercase letters and numbers, with words separated by "-" or "_". ex: "#marketing"
    - `:users` [list of CostCenter.User structs or maps]: entities with access to the cost center and their permissions. ex: [%StarkBank.CostCenter.User{id: "5656565656565656", type: "member", permissions: ["view", "request"]}]
    - `:rules` [list of CostCenter.Rule structs or maps]: approval rules. At least one rule must have amount_trigger=1. ex: [%StarkBank.CostCenter.Rule{name: "Default", amount_trigger: 1, approvals_required: 1, eligibles: [%StarkBank.CostCenter.Eligible{id: "5656565656565656", type: "member"}]}]
    - `:self_approval` [bool]: whether the entity that created a payment request can also approve it. ex: false

  ## Parameters (optional):
    - `:policy` [CostCenter.Policy struct or map, default nil]: restrictions on the payment types and receivers allowed in the cost center. ex: %StarkBank.CostCenter.Policy{payment_types: ["transfer"]}. A policy passed as a map must use the API's camelCase string keys (e.g. %{"paymentTypes" => ["transfer"]}), as maps are sent as they are.
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - CostCenter struct with updated attributes
  """
  @spec create(
          name: binary,
          users: [CostCenterUser.t() | map()],
          rules: [Rule.t() | map()],
          self_approval: boolean,
          policy: Policy.t() | map() | nil,
          user: Project.t() | Organization.t() | ApiClient.t() | nil
        ) :: {:ok, CostCenter.t()} | {:error, [Error.t()]}
  def create(parameters \\ []) do
    %{user: user, center: center} = build_center(parameters)
    Rest.post_single(resource(), center, %{user: user})
  end

  @doc """
  Same as create(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec create!(
          name: binary,
          users: [CostCenterUser.t() | map()],
          rules: [Rule.t() | map()],
          self_approval: boolean,
          policy: Policy.t() | map() | nil,
          user: Project.t() | Organization.t() | ApiClient.t() | nil
        ) :: any
  def create!(parameters \\ []) do
    %{user: user, center: center} = build_center(parameters)
    Rest.post_single!(resource(), center, %{user: user})
  end

  @doc """
  Receive a single CostCenter struct previously created in the Stark Bank API by passing its id

  ## Parameters (required):
    - `id` [string]: struct unique id. ex: "5656565656565656"

  ## Options:
    - `:expand` [list of strings, default nil]: fields to expand information. Options: ["emailBoxes"]
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - CostCenter struct with updated attributes
  """
  @spec get(binary, expand: [binary], user: Project.t() | Organization.t() | ApiClient.t() | nil) ::
          {:ok, CostCenter.t()} | {:error, [Error.t()]}
  def get(id, options \\ []) do
    Rest.get_id(resource(), id, options)
  end

  @doc """
  Same as get(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec get!(binary, expand: [binary], user: Project.t() | Organization.t() | ApiClient.t() | nil) :: CostCenter.t()
  def get!(id, options \\ []) do
    Rest.get_id!(resource(), id, options)
  end

  @doc """
  Receive a stream of CostCenter structs previously created in the Stark Bank API
  When searching, matches may be spread across pages, so leave limit as nil to read every page.

  ## Options:
    - `:limit` [integer, default nil]: maximum number of structs to be retrieved. Unlimited if nil. ex: 35
    - `:ids` [list of strings, default nil]: list of ids to filter retrieved structs. ex: ["5656565656565656", "4545454545454545"]
    - `:search` [string, default nil]: search cost centers by name. ex: "#marketing"
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - stream of CostCenter structs with updated attributes
  """
  @spec query(
          limit: integer,
          ids: [binary],
          search: binary,
          user: Project.t() | Organization.t() | ApiClient.t()
        ) ::
          ({:cont, {:ok, [CostCenter.t()]}}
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
          ids: [binary],
          search: binary,
          user: Project.t() | Organization.t() | ApiClient.t()
        ) ::
          ({:cont, [CostCenter.t()]} | {:halt, any} | {:suspend, any}, any -> any)
  def query!(options \\ []) do
    Rest.get_list!(resource(), options)
  end

  @doc """
  Receive a list of up to 100 CostCenter structs previously created in the Stark Bank API and the cursor to the next page.
  Use this function instead of query if you want to manually page your requests.
  When searching, matches may be spread across pages, so keep following the cursor until it is nil.

  ## Options:
    - `:cursor` [string, default nil]: cursor returned on the previous page function call
    - `:limit` [integer, default 100]: maximum number of structs to be retrieved. It must be an integer between 1 and 100. ex: 50
    - `:ids` [list of strings, default nil]: list of ids to filter retrieved structs. ex: ["5656565656565656", "4545454545454545"]
    - `:search` [string, default nil]: search cost centers by name. ex: "#marketing"
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - list of CostCenter structs with updated attributes
    - cursor to retrieve the next page of CostCenter structs
  """
  @spec page(
          cursor: binary,
          limit: integer,
          ids: [binary],
          search: binary,
          user: Project.t() | Organization.t() | ApiClient.t()
        ) :: {:ok, {binary, [CostCenter.t()]}} | {:error, [Error.t()]}
  def page(options \\ []) do
    Rest.get_page(resource(), options)
  end

  @doc """
  Same as page(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec page!(
          cursor: binary,
          limit: integer,
          ids: [binary],
          search: binary,
          user: Project.t() | Organization.t() | ApiClient.t()
        ) :: {binary, [CostCenter.t()]}
  def page!(options \\ []) do
    Rest.get_page!(resource(), options)
  end

  @doc """
  Update a CostCenter by passing its id. At least one parameter must be informed, and the ones left out are kept unchanged.
  users and rules replace the whole list, so send every user or rule the cost center must keep.
  A partial policy clears the restrictions it leaves out. To remove all restrictions, send a policy with every list empty.

  ## Parameters (required):
    - `id` [string]: CostCenter id. ex: "5656565656565656"

  ## Parameters (optional):
    - `:name` [string, default nil]: new cost center name, following the same format as on creation. ex: "#marketing-latam"
    - `:users` [list of CostCenter.User structs or maps, default nil]: new list of entities with access to the cost center.
    - `:rules` [list of CostCenter.Rule structs or maps, default nil]: new list of approval rules, following the same constraints as on creation.
    - `:self_approval` [bool, default nil]: whether the entity that created a payment request can also approve it. ex: true
    - `:policy` [CostCenter.Policy struct or map, default nil]: new policy. ex: %StarkBank.CostCenter.Policy{payment_types: ["transfer", "boleto-payment"]}. A policy passed as a map must use the API's camelCase string keys (e.g. %{"paymentTypes" => ["transfer"]}), as maps are sent as they are.
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - target CostCenter with updated attributes
  """
  @spec update(
          binary,
          name: binary,
          users: [CostCenterUser.t() | map()],
          rules: [Rule.t() | map()],
          self_approval: boolean,
          policy: Policy.t() | map(),
          user: Project.t() | Organization.t() | ApiClient.t()
        ) :: {:ok, CostCenter.t()} | {:error, [Error.t()]}
  def update(id, parameters \\ []) do
    Rest.patch_id(resource(), id, parameters |> Enum.into(%{}))
  end

  @doc """
  Same as update(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec update!(
          binary,
          name: binary,
          users: [CostCenterUser.t() | map()],
          rules: [Rule.t() | map()],
          self_approval: boolean,
          policy: Policy.t() | map(),
          user: Project.t() | Organization.t() | ApiClient.t()
        ) :: CostCenter.t()
  def update!(id, parameters \\ []) do
    Rest.patch_id!(resource(), id, parameters |> Enum.into(%{}))
  end

  @doc """
  Delete a CostCenter previously created in the Stark Bank API. This action cannot be undone.
  Payment requests still pending in the cost center are not canceled, so resolve them before deleting it.

  ## Parameters (required):
    - `id` [string]: CostCenter unique id. ex: "5656565656565656"

  ## Options:
    - `:user` [Organization/Project/ApiClient, default nil]: Organization, Project or ApiClient struct returned from StarkBank.project(). Only necessary if default project, organization or api client has not been set in configs.

  ## Return:
    - deleted CostCenter struct
  """
  @spec delete(binary, user: Project.t() | Organization.t() | ApiClient.t() | nil) :: {:ok, CostCenter.t()} | {:error, [Error.t()]}
  def delete(id, options \\ []) do
    Rest.delete_id(resource(), id, options)
  end

  @doc """
  Same as delete(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec delete!(binary, user: Project.t() | Organization.t() | ApiClient.t() | nil) :: CostCenter.t()
  def delete!(id, options \\ []) do
    Rest.delete_id!(resource(), id, options)
  end

  defp build_center(parameters) do
    %{user: user, name: name, users: users, rules: rules, self_approval: self_approval, policy: policy} =
      Enum.into(
        parameters |> Check.enforced_keys([:name, :users, :rules, :self_approval]),
        %{user: nil, policy: nil}
      )

    %{
      user: user,
      center: %CostCenter{name: name, users: users, rules: rules, self_approval: self_approval, policy: policy}
    }
  end

  @doc false
  def resource() do
    {
      "CostCenter",
      &resource_maker/1
    }
  end

  @doc false
  def resource_maker(json) do
    %CostCenter{
      name: json[:name],
      users: json[:users] |> CostCenterUser.parse_users(),
      rules: json[:rules] |> Rule.parse_rules(),
      self_approval: json[:self_approval],
      policy: json[:policy] |> Policy.parse_policy(),
      id: json[:id],
      email_boxes: json[:email_boxes],
      badge_count: json[:badge_count],
      created: json[:created] |> Check.datetime(),
      updated: json[:updated] |> Check.datetime()
    }
  end
end
