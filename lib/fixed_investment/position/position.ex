defmodule StarkBank.FixedInvestment.Position do
  alias __MODULE__, as: Position

  @moduledoc """
  Groups FixedInvestment.Position related functions
  """

  @doc """
  The FixedInvestment.Position struct displays the consolidated position of your
  FixedInvestments between two dates. It is returned by StarkBank.FixedInvestment.position().

  Attributes (return-only):
    - `:initial_nominal_amount` [integer]: nominal amount invested at the start date, in cents. ex: 161265163 (= R$ 1,612,651.63)
    - `:deposited_amount` [integer]: amount deposited into investments in the period, in cents. ex: 1900000 (= R$ 19,000.00)
    - `:withdrawn_amount` [integer]: amount withdrawn from investments in the period, in cents. ex: 417054 (= R$ 4,170.54)
    - `:yield_amount` [integer]: gross yield in the period, in cents. ex: 81894 (= R$ 818.94)
    - `:final_nominal_amount` [integer]: nominal amount invested at the end date, in cents. ex: 162829295 (= R$ 1,628,292.95)
    - `:ir_preview` [integer]: preview of the income tax (IR) due, in cents. ex: 1256365 (= R$ 12,563.65)
    - `:regressive_and_fee_preview` [integer]: preview of the regressive tax and fees due, in cents. ex: 3824 (= R$ 38.24)
  """
  defstruct [
    :initial_nominal_amount,
    :deposited_amount,
    :withdrawn_amount,
    :yield_amount,
    :final_nominal_amount,
    :ir_preview,
    :regressive_and_fee_preview
  ]

  @type t() :: %__MODULE__{}

  @doc false
  def resource_maker(json) do
    %Position{
      initial_nominal_amount: json[:initial_nominal_amount],
      deposited_amount: json[:deposited_amount],
      withdrawn_amount: json[:withdrawn_amount],
      yield_amount: json[:yield_amount],
      final_nominal_amount: json[:final_nominal_amount],
      ir_preview: json[:ir_preview],
      regressive_and_fee_preview: json[:regressive_and_fee_preview]
    }
  end
end
