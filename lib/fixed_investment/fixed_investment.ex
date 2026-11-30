defmodule StarkBank.FixedInvestment do
  alias __MODULE__, as: FixedInvestment
  alias StarkBank.Utils.Rest
  alias StarkBank.Utils.Check
  alias StarkBank.Utils.API
  alias StarkBank.Utils.JSON
  alias StarkBank.Utils.Request
  alias StarkBank.FixedInvestment.Position
  alias StarkBank.User.Project
  alias StarkBank.User.Organization
  alias StarkBank.Error

  @moduledoc """
  Groups FixedInvestment related functions
  """

  @doc """
  A FixedInvestment applies your account balance in a digital fixed income product indexed to the CDI.
  When you initialize a FixedInvestment, the entity will not be automatically
  created in the Stark Bank API. The 'create' function sends the structs
  to the Stark Bank API and returns the list of created structs.
  Investments can be created at any time, but they only start to yield on the same day when created
  on a business day from 10 AM to 5 PM, Brasília time (GMT-3). Investments created outside this window
  start to yield on the next business day. The minimum amount to be invested is 100000 (= R$ 1,000.00),
  and a partial withdrawal must leave at least 100000 (= R$ 1,000.00) in the investment.

  Parameters (required):
    - `:amount` [integer]: amount available in the investment in cents. It changes with the yield, the taxes and every withdrawal. ex: 101360 (= R$ 1,013.60)
    - `:type` [string]: investment type. Options: "deposit" (uses the account balance)

  Parameters (optional):
    - `:due` [DateTime or string, default nil]: due datetime of the investment. If not informed, it is set by Stark Bank. ex: ~U[2027-11-13 09:30:00.000000Z]
    - `:tags` [list of strings, default nil]: list of strings for reference when searching for investments. ex: ["reserve", "monthly"]

  Attributes (return-only):
    - `:id` [string]: unique id returned when the FixedInvestment is created. ex: "5656565656565656"
    - `:nominal_amount` [integer]: amount originally invested in cents. It does not change after withdrawals. ex: 100000 (= R$ 1,000.00)
    - `:yield_amount` [integer]: gross yield of the investment in cents. ex: 1754 (= R$ 17.54)
    - `:tax` [integer]: total amount of taxes in cents, the sum of the amounts in taxes. ex: 394 (= R$ 3.94)
    - `:taxes` [list of maps]: list of taxes with type and amount. ex: [%{"type" => "ir", "amount" => 394}]
    - `:start_date` [Date]: date the investment starts to yield. ex: ~D[2025-02-13]
    - `:interest` [float]: percentage of the index paid by the investment. ex: 100 (= 100% of the CDI)
    - `:interest_type` [string]: index the investment yields over. ex: "cdi"
    - `:status` [string]: current FixedInvestment status. ex: "processing", "active", "failed" or "voided"
    - `:transactions` [list of maps]: ledger transactions linked to the investment. The first one is the deposit into the investment, and each following one is a withdrawal. ex: [%{"id" => "5656565656565656"}]
    - `:created` [DateTime]: creation datetime for the FixedInvestment. ex: ~U[2020-03-26 19:32:35.418698Z]
    - `:updated` [DateTime]: latest update datetime for the FixedInvestment. ex: ~U[2020-03-26 19:32:35.418698Z]
  """
  defstruct [
    :id,
    :amount,
    :nominal_amount,
    :yield_amount,
    :tax,
    :taxes,
    :start_date,
    :interest,
    :interest_type,
    :type,
    :status,
    :tags,
    :transactions,
    :due,
    :created,
    :updated
  ]

  @type t() :: %__MODULE__{}

  @doc """
  Send a list of FixedInvestment structs for creation in the Stark Bank API

  ## Parameters (required):
    - `investments` [list of FixedInvestment structs]: list of FixedInvestment structs to be created in the API

  ## Options:
    - `:user` [Organization/Project, default nil]: Organization or Project struct returned from StarkBank.project(). Only necessary if default project or organization has not been set in configs.

  ## Return:
    - list of FixedInvestment structs with updated attributes
  """
  @spec create([FixedInvestment.t() | map()], user: Project.t() | Organization.t() | nil) ::
          {:ok, [FixedInvestment.t()]} | {:error, [Error.t()]}
  def create(investments, options \\ []) do
    Rest.post(resource(), investments, options)
  end

  @doc """
  Same as create(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec create!([FixedInvestment.t() | map()], user: Project.t() | Organization.t() | nil) :: [FixedInvestment.t()]
  def create!(investments, options \\ []) do
    Rest.post!(resource(), investments, options)
  end

  @doc """
  Receive a single FixedInvestment struct previously created in the Stark Bank API by passing its id

  ## Parameters (required):
    - `id` [string]: struct unique id. ex: "5656565656565656"

  ## Options:
    - `:user` [Organization/Project, default nil]: Organization or Project struct returned from StarkBank.project(). Only necessary if default project or organization has not been set in configs.

  ## Return:
    - FixedInvestment struct with updated attributes
  """
  @spec get(binary, user: Project.t() | Organization.t() | nil) ::
          {:ok, FixedInvestment.t()} | {:error, [%Error{}]}
  def get(id, options \\ []) do
    Rest.get_id(resource(), id, options)
  end

  @doc """
  Same as get(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec get!(binary, user: Project.t() | Organization.t() | nil) :: FixedInvestment.t()
  def get!(id, options \\ []) do
    Rest.get_id!(resource(), id, options)
  end

  @doc """
  Receive a stream of FixedInvestment structs previously created in the Stark Bank API

  ## Options:
    - `:limit` [integer, default nil]: maximum number of structs to be retrieved. Unlimited if nil. ex: 35
    - `:after` [Date or string, default nil]: date filter for structs created only after specified date. ex: ~D[2020-03-25]
    - `:before` [Date or string, default nil]: date filter for structs created only before specified date. ex: ~D[2020-03-25]
    - `:status` [list of strings, default nil]: filter for status of retrieved structs. ex: ["active", "voided"]
    - `:sort` [string, default "-created"]: sort order considered in response. Valid options are "created" or "-created".
    - `:user` [Organization/Project, default nil]: Organization or Project struct returned from StarkBank.project(). Only necessary if default project or organization has not been set in configs.

  ## Return:
    - stream of FixedInvestment structs with updated attributes
  """
  @spec query(
          limit: integer,
          after: Date.t() | binary,
          before: Date.t() | binary,
          status: [binary],
          sort: binary,
          user: Project.t() | Organization.t()
        ) ::
          ({:cont, {:ok, [FixedInvestment.t()]}}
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
          status: [binary],
          sort: binary,
          user: Project.t() | Organization.t()
        ) ::
          ({:cont, [FixedInvestment.t()]} | {:halt, any} | {:suspend, any}, any -> any)
  def query!(options \\ []) do
    Rest.get_list!(resource(), options)
  end

  @doc """
  Receive a list of up to 100 FixedInvestment structs previously created in the Stark Bank API and the cursor to the next page.
  Use this function instead of query if you want to manually page your requests.

  ## Options:
    - `:cursor` [string, default nil]: cursor returned on the previous page function call
    - `:limit` [integer, default nil]: maximum number of structs to be retrieved. It must be an integer between 1 and 100. ex: 50
    - `:after` [Date or string, default nil]: date filter for structs created only after specified date. ex: ~D[2020-03-25]
    - `:before` [Date or string, default nil]: date filter for structs created only before specified date. ex: ~D[2020-03-25]
    - `:status` [list of strings, default nil]: filter for status of retrieved structs. ex: ["active", "voided"]
    - `:sort` [string, default "-created"]: sort order considered in response. Valid options are "created" or "-created".
    - `:user` [Organization/Project, default nil]: Organization or Project struct returned from StarkBank.project(). Only necessary if default project or organization has not been set in configs.

  ## Return:
    - list of FixedInvestment structs with updated attributes and cursor to retrieve the next page of FixedInvestment objects
  """
  @spec page(
          cursor: binary,
          limit: integer,
          after: Date.t() | binary,
          before: Date.t() | binary,
          status: [binary],
          sort: binary,
          user: Project.t() | Organization.t()
        ) ::
          {:ok, {binary, [FixedInvestment.t()]}} | {:error, [%Error{}]}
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
          status: [binary],
          sort: binary,
          user: Project.t() | Organization.t()
        ) ::
          {binary, [FixedInvestment.t()]}
  def page!(options \\ []) do
    Rest.get_page!(resource(), options)
  end

  @doc """
  Withdraw from one or more FixedInvestments by setting the amount that remains in each of them.
  The difference is withdrawn. The investment stays active while the withdrawal is processed,
  and a full withdrawal makes it voided.

  ## Parameters (required):
    - `investments` [list of maps]: list of withdrawals, each with the investment `:id` and the `:amount` in cents that remains in it. Send 0 to withdraw everything. For a partial withdrawal, at least 100000 (= R$ 1,000.00) must remain. ex: [%{id: "5656565656565656", amount: 500000}]

  ## Options:
    - `:user` [Organization/Project, default nil]: Organization or Project struct returned from StarkBank.project(). Only necessary if default project or organization has not been set in configs.

  ## Return:
    - list of FixedInvestment structs with updated attributes
  """
  @spec patch([map()], user: Project.t() | Organization.t() | nil) ::
          {:ok, [FixedInvestment.t()]} | {:error, [Error.t()]}
  def patch(investments, options \\ []) do
    Rest.patch_multi(resource(), investments, options)
  end

  @doc """
  Same as patch(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec patch!([map()], user: Project.t() | Organization.t() | nil) :: [FixedInvestment.t()]
  def patch!(investments, options \\ []) do
    Rest.patch_multi!(resource(), investments, options)
  end

  @doc """
  Receive the consolidated position of your FixedInvestments between two dates

  ## Options (required):
    - `:after` [Date or string]: start date of the position. ex: ~D[2026-11-26]
    - `:before` [Date or string]: end date of the position. ex: ~D[2027-11-26]

  ## Options:
    - `:user` [Organization/Project, default nil]: Organization or Project struct returned from StarkBank.project(). Only necessary if default project or organization has not been set in configs.

  ## Return:
    - FixedInvestment.Position struct with the consolidated amounts of the period
  """
  @spec position(
          after: Date.t() | binary,
          before: Date.t() | binary,
          user: Project.t() | Organization.t() | nil
        ) :: {:ok, Position.t()} | {:error, [Error.t()]}
  def position(options) do
    with {:ok, query} <- position_query(options),
         {:ok, response} <- Request.fetch(:get, "fixed-investment/position", query: query, user: options[:user]) do
      response |> JSON.decode!() |> parse_position()
    end
  end

  @doc """
  Same as position(), but it will unwrap the error tuple and raise in case of errors.
  """
  @spec position!(
          after: Date.t() | binary,
          before: Date.t() | binary,
          user: Project.t() | Organization.t() | nil
        ) :: Position.t()
  def position!(options) do
    case position(options) do
      {:ok, position} -> position
      {:error, errors} -> raise API.errors_to_string(errors)
    end
  end

  defp parse_position(%{"response" => position}) when is_map(position) do
    {:ok, API.from_api_json(position, &Position.resource_maker/1)}
  end

  defp parse_position(_json) do
    {:error, [%Error{code: "unknownError", message: "position answer has no response object"}]}
  end

  defp position_query(options) do
    with {:ok, after_date} <- position_date(options[:after], :after),
         {:ok, before_date} <- position_date(options[:before], :before) do
      {:ok, %{after: after_date, before: before_date}}
    end
  end

  defp position_date(nil, _key) do
    {:error, [%Error{code: "inputError", message: "position requires both :after and :before dates"}]}
  end

  defp position_date(date, key) when is_binary(date) do
    case Date.from_iso8601(date) do
      {:ok, parsed} ->
        {:ok, parsed}

      {:error, _reason} ->
        message = "position :#{key} must be a YYYY-MM-DD date, got #{inspect(date)}"
        {:error, [%Error{code: "inputError", message: message}]}
    end
  end

  defp position_date(date, _key), do: {:ok, Check.date(date)}

  @doc false
  def resource() do
    {
      "FixedInvestment",
      &resource_maker/1
    }
  end

  @doc false
  def resource_maker(json) do
    %FixedInvestment{
      id: json[:id],
      amount: json[:amount],
      nominal_amount: json[:nominal_amount],
      yield_amount: json[:yield_amount],
      tax: json[:tax],
      taxes: json[:taxes],
      start_date: json[:start_date] |> Check.date(),
      interest: json[:interest],
      interest_type: json[:interest_type],
      type: json[:type],
      status: json[:status],
      tags: json[:tags],
      transactions: json[:transactions],
      due: json[:due] |> Check.datetime(),
      created: json[:created] |> Check.datetime(),
      updated: json[:updated] |> Check.datetime()
    }
  end
end
