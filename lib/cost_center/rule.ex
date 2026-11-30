defmodule StarkBank.CostCenter.Rule do
  alias __MODULE__, as: Rule
  alias StarkBank.CostCenter.Eligible
  alias StarkBank.Utils.API

  @moduledoc """
  Groups CostCenter.Rule related functions
  """

  @doc """
  The CostCenter.Rule struct defines the approvals a payment request needs before it is paid.
  A rule is activated when the request amount is greater than or equal to its amount_trigger, and every
  activated rule must collect approvals_required approvals from its eligibles.
  At least one rule of the CostCenter must have amount_trigger=1, two rules cannot have the same set of
  eligibles, and approvals_required cannot be greater than the number of eligibles.

  ## Parameters (required):
    - `:name` [string]: rule name. ex: "Default"
    - `:amount_trigger` [integer]: minimum request amount, in cents, that activates the rule. Must be at least 1. ex: 1 (= R$ 0.01)
    - `:approvals_required` [integer]: number of approvals the request needs from the eligibles. ex: 1
    - `:eligibles` [list of CostCenter.Eligible structs or maps]: entities allowed to approve. ex: [%StarkBank.CostCenter.Eligible{id: "5656565656565656", type: "member"}]
  """
  @enforce_keys [:name, :amount_trigger, :approvals_required, :eligibles]
  defstruct [:name, :amount_trigger, :approvals_required, :eligibles]

  @type t() :: %__MODULE__{}

  @doc false
  def parse_rules(nil), do: nil

  def parse_rules(rules) do
    Enum.map(rules, fn
      %Rule{} = rule -> rule
      rule -> rule |> API.from_api_json(&resource_maker/1)
    end)
  end

  @doc false
  def resource_maker(json) do
    %Rule{
      name: json[:name],
      amount_trigger: json[:amount_trigger],
      approvals_required: json[:approvals_required],
      eligibles: json[:eligibles] |> Eligible.parse_eligibles()
    }
  end
end
