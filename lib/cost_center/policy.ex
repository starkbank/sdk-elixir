defmodule StarkBank.CostCenter.Policy do
  alias __MODULE__, as: Policy
  alias StarkBank.Utils.API

  @moduledoc """
  Groups CostCenter.Policy related functions
  """

  @doc """
  The CostCenter.Policy struct restricts the payments that can be requested in a CostCenter.
  An empty or missing list means no restriction on that dimension.
  allowed_tax_ids, allowed_pix_keys and allowed_accounts are evaluated together: a payment passes if it matches
  at least one of the restrictions it can be compared to. A payment that carries none of the restricted data,
  such as a utility payment, is not blocked by them, so use payment_types to block those.
  The policy is checked when the request is created and again right before the payment is sent.

  ## Parameters (optional):
    - `:payment_types` [list of strings, default nil]: allowed payment types. Options: "transfer", "boleto-payment", "utility-payment", "tax-payment", "darf-payment", "brcode-payment", "starkcode-payment", "transaction", "str-bacen-payment", "str-internal-request", "str-external-request", "str-institution-request" or "str-institution-reversal". ex: ["transfer", "brcode-payment"]
    - `:allowed_tax_ids` [list of strings, default nil]: up to 100 receiver CPFs or CNPJs, with or without punctuation. ex: ["20.018.183/0001-80"]
    - `:allowed_pix_keys` [list of strings, default nil]: up to 100 receiver Pix keys. ex: ["tony@starkbank.com"]
    - `:allowed_accounts` [list of maps, default nil]: up to 100 receiver accounts, each with "bankCode", "branchCode", "accountNumber" and "taxId", all mandatory. ex: [%{"bankCode" => "20018183", "branchCode" => "0001", "accountNumber" => "6341320293413440", "taxId" => "20.018.183/0001-80"}]
  """
  defstruct [:payment_types, :allowed_tax_ids, :allowed_pix_keys, :allowed_accounts]

  @type t() :: %__MODULE__{}

  @doc false
  def parse_policy(nil), do: nil

  def parse_policy(%Policy{} = policy), do: policy

  def parse_policy(policy), do: policy |> API.from_api_json(&resource_maker/1)

  @doc false
  def resource_maker(json) do
    %Policy{
      payment_types: json[:payment_types],
      allowed_tax_ids: json[:allowed_tax_ids],
      allowed_pix_keys: json[:allowed_pix_keys],
      allowed_accounts: json[:allowed_accounts]
    }
  end
end
