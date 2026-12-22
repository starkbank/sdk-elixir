defmodule StarkBank.ApiClient do
  alias __MODULE__, as: ApiClient
  alias StarkBank.User

  @moduledoc false
  defstruct [:environment, :id, :access_id, :private_key, :workspace_id]

  def validate(environment, id, private_key, workspace_id) do
    {environment, private_key} = User.validate(private_key, environment)

    %ApiClient{
      environment: environment,
      id: id,
      access_id: access_id(id, workspace_id),
      private_key: private_key,
      workspace_id: workspace_id,
    }
  end

  def replace(api_client, workspace_id) do
    %ApiClient{
      environment: api_client.environment,
      id: api_client.id,
      access_id: access_id(api_client.id, workspace_id),
      private_key: api_client.private_key,
      workspace_id: workspace_id,
    }
  end

  defp access_id(id, workspace_id) when workspace_id in [nil, ""] do
    "api-client/#{id}"
  end

  defp access_id(id, workspace_id) do
    "api-client/#{id}/workspace/#{workspace_id}"
  end
end
