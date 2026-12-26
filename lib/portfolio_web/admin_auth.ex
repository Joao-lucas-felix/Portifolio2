defmodule PortfolioWeb.AdminAuth do
  use PortfolioWeb, :verified_routes

  import Plug.Conn
  import Phoenix.LiveView, only: [attach_hook: 4]
  alias Portfolio.Admin

  # Preserva as opções recebidas pelo plug.
  def init(opts), do: opts

  # Bloqueia requisições administrativas sem uma sessão ativa.
  def call(conn, _opts) do
    if Admin.active_session?(get_session(conn, :admin_token)) do
      conn
    else
      conn |> Phoenix.Controller.redirect(to: ~p"/admin/login") |> halt()
    end
  end

  # Valida o acesso ao montar a LiveView e instala a verificação de eventos.
  def on_mount(:require_admin, _params, session, socket) do
    token = session["admin_token"]

    if Admin.active_session?(token) do
      {:cont,
       attach_hook(socket, :require_admin, :handle_event, &authorize_event(&1, &2, &3, token))}
    else
      {:halt, Phoenix.LiveView.redirect(socket, to: ~p"/admin/login")}
    end
  end

  # Impede que eventos cheguem aos handlers após expiração ou revogação.
  defp authorize_event(_event, _params, socket, token) do
    if Admin.active_session?(token) do
      {:cont, socket}
    else
      {:halt, Phoenix.LiveView.redirect(socket, to: ~p"/admin/login")}
    end
  end
end
