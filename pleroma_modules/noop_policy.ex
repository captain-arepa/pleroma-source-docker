defmodule Pleroma.Custom.MRF.NoopPolicy do
  @moduledoc "Sample custom MRF policy that leaves activities unchanged."

  @behaviour Pleroma.Web.ActivityPub.MRF.Policy

  @impl true
  def filter(activity) do
    {:ok, activity}
  end

  @impl true
  def describe do
    {:ok, %{}}
  end
end
