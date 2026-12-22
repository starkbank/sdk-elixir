defmodule StarkBank.CostCenter.Eligible do
  alias __MODULE__, as: Eligible
  alias StarkBank.Utils.API

  @moduledoc """
  Groups CostCenter.Eligible related functions
  """

  @doc """
  The CostCenter.Eligible struct identifies an entity allowed to approve the payment requests that activate a CostCenter.Rule.

  ## Parameters (required):
    - `:id` [string]: unique id of the entity allowed to approve. ex: "5656565656565656"
    - `:type` [string]: entity type. Options: "member", "project", "organization", "box" or "system"

  ## Attributes (return-only):
    - `:name` [string]: entity name. ex: "Tony Stark"
    - `:email` [string]: entity email. ex: "tony@starkbank.com"
    - `:picture_url` [string]: entity profile picture URL
    - `:status` [string]: entity status. ex: "active"
  """
  @enforce_keys [:id, :type]
  defstruct [:id, :type, :name, :email, :picture_url, :status]

  @type t() :: %__MODULE__{}

  @doc false
  def parse_eligibles(nil), do: nil

  def parse_eligibles(eligibles) do
    Enum.map(eligibles, fn
      %Eligible{} = eligible -> eligible
      eligible -> eligible |> API.from_api_json(&resource_maker/1)
    end)
  end

  @doc false
  def resource_maker(json) do
    %Eligible{
      id: json[:id],
      type: json[:type],
      name: json[:name],
      email: json[:email],
      picture_url: json[:picture_url],
      status: json[:status]
    }
  end
end
