defmodule StarkBank.CostCenter.User do
  alias __MODULE__, as: User
  alias StarkBank.Utils.API

  @moduledoc """
  Groups CostCenter.User related functions
  """

  @doc """
  The CostCenter.User struct grants a member, project or other entity access to a CostCenter.

  ## Parameters (required):
    - `:id` [string]: unique id of the entity receiving access. ex: "5656565656565656"
    - `:type` [string]: entity type. Options: "member", "project", "organization", "box" or "system"
    - `:permissions` [list of strings]: permissions granted to the entity. Options: "view" (see the cost center and its requests), "request" (create payment requests) and "schedule" (schedule approved requests in the Web Banking). ex: ["view", "request"]

  ## Attributes (return-only):
    - `:name` [string]: entity name. ex: "Tony Stark"
    - `:email` [string]: entity email. ex: "tony@starkbank.com"
    - `:picture_url` [string]: entity profile picture URL
    - `:status` [string]: entity status. ex: "active"
  """
  @enforce_keys [:id, :type, :permissions]
  defstruct [:id, :type, :permissions, :name, :email, :picture_url, :status]

  @type t() :: %__MODULE__{}

  @doc false
  def parse_users(nil), do: nil

  def parse_users(users) do
    Enum.map(users, fn
      %User{} = user -> user
      user -> user |> API.from_api_json(&resource_maker/1)
    end)
  end

  @doc false
  def resource_maker(json) do
    %User{
      id: json[:id],
      type: json[:type],
      permissions: json[:permissions],
      name: json[:name],
      email: json[:email],
      picture_url: json[:picture_url],
      status: json[:status]
    }
  end
end
