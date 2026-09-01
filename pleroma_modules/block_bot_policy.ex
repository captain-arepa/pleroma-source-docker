# Pleroma: A lightweight social networking server
# Copyright © 2017-2021 Pleroma Authors <https://pleroma.social/>
# SPDX-License-Identifier: AGPL-3.0-only

defmodule Pleroma.Web.ActivityPub.MRF.BlockBotPolicy do
  alias Pleroma.User
  alias Pleroma.Web.CommonAPI

  @moduledoc "Notify local users upon remote block."

  @behaviour Pleroma.Web.ActivityPub.MRF.Policy

  defp classify(%{"type" => "Block", "object" => object}),
    do: {true, "you are now blocked", object}

  defp classify(%{
         "type" => "Undo",
         "object" => %{"type" => "Block", "object" => object}
       }),
       do: {true, "you are now unblocked", object}

  defp classify(%{
         "type" => "Undo",
         "actor" => apid,
         "object" => %{"type" => "Follow", "object" => object}
       }) do
    with %User{} = actor <- User.get_cached_by_ap_id(apid),
         %User{} = recipient <- User.get_cached_by_ap_id(object),
         true <- Pleroma.FollowingRelationship.following?(actor, recipient) do
      {true, "you are now unfollowed", object}
    else
      _ -> {true, "follow request was withdrawn", object}
    end
  end

  defp classify(_), do: {false, nil, nil}

  defp remote_or_displaying_local?(%User{local: false}), do: true

  defp remote_or_displaying_local?(_),
    do: Pleroma.Config.get([:mrf_blockbotpolicy, :display_local])

  defp report?(%{"type" => "Flag", "object" => objects}) do
    case objects do
      [head | tail] when is_binary(head) -> {true, tail, head}
      s when is_binary(s) -> {true, [], s}
      _ -> {true, [], nil}
    end
  end

  defp report?(_), do: {false, [], nil}

  defp extract_reported_post(post) do
    case post do
      %{"id" => id} -> id
      s when is_binary(s) -> s
      _ -> nil
    end
  end

  defp notify_eligible?(actor, recipient),
    do: recipient.local && remote_or_displaying_local?(actor) && !User.blocks?(recipient, actor)

  @impl true
  def filter(message) do
    bot_user = Pleroma.Config.get([:mrf_blockbotpolicy, :user])

    with {true, action, object} <- classify(message),
         %User{} = actor <- User.get_cached_by_ap_id(message["actor"]),
         %User{} = recipient <- User.get_cached_by_ap_id(object),
         true <- notify_eligible?(actor, recipient) do
      CommonAPI.post(User.get_by_nickname(bot_user), %{
        status: "@" <> recipient.nickname <> " " <> action <> " by " <> actor.nickname,
        visibility: "direct"
      })
    end

    with {true, objects, to} <- report?(message),
         %User{} = actor <- User.get_cached_by_ap_id(message["actor"]),
         %User{} = recipient <- User.get_cached_by_ap_id(to),
         true <- notify_eligible?(actor, recipient) do
      posts =
        objects
        |> Enum.map(&extract_reported_post/1)
        |> Enum.reject(&is_nil/1)
        |> Enum.map(fn s -> "- " <> s end)
        |> Enum.join("\n")
        |> (fn s ->
              case s do
                "" -> ""
                s -> "\n\nReported objects are:\n" <> s
              end
            end).()

      comment =
        case message["content"] do
          "" -> ""
          s when is_binary(s) -> " with comment:\n\n" <> s
          _ -> ""
        end

      CommonAPI.post(User.get_by_nickname(bot_user), %{
        status:
          "@" <>
            recipient.nickname <> " you were reported by " <> actor.nickname <> comment <> posts,
        visibility: "direct"
      })
    end

    {:ok, message}
  end

  @impl true
  def config_description do
    %{
      key: :mrf_blockbotpolicy,
      related_policy: "Pleroma.Web.ActivityPub.MRF.BlockBotPolicy",
      label: "BlockBot notifications",
      description: @moduledoc,
      children: [
        %{
          key: :user,
          type: :string,
          description: "A name of blockbot account",
          suggestions: ["blockbot"]
        },
        %{
          key: :display_local,
          type: :boolean,
          description: "Display local blocks/reports"
        }
      ]
    }
  end

  #  @impl true
  #  def describe,
  #    do: {:ok, %{mrf_blockbotpolicy: Pleroma.Config.get(:mrf_blockbotpolicy) |> Enum.into(%{})}}

  @impl true
  def describe do
    {:ok, %{}}
  end
end
