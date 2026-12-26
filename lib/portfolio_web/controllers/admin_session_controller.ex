defmodule PortfolioWeb.AdminSessionController do
  use PortfolioWeb, :controller

  alias Portfolio.Admin

  # Renderiza o formulário de entrada.
  def new(conn, _params), do: render(conn, :new, form: Phoenix.Component.to_form(%{}, as: :admin))

  # Verifica as credenciais e substitui a sessão anterior.
  def create(conn, %{"admin" => %{"username" => username, "password" => password}}) do
    if Admin.authenticate?(username, password) do
      {:ok, token} = Admin.start_session()
      revoke_session(conn)
      Plug.CSRFProtection.delete_csrf_token()

      conn
      |> configure_session(renew: true)
      |> clear_session()
      |> put_session(:admin_token, token)
      |> put_session(:live_socket_id, "admin_sessions:" <> token)
      |> redirect(to: ~p"/admin")
    else
      reject_login(conn)
    end
  end

  # Trata uma submissão incompleta como credenciais inválidas.
  def create(conn, _params), do: reject_login(conn)

  # Revoga a sessão e descarta seu cookie.
  def delete(conn, _params) do
    revoke_session(conn)
    conn |> configure_session(drop: true) |> redirect(to: ~p"/admin/login")
  end

  # Exibe a mesma mensagem para todas as falhas de autenticação.
  defp reject_login(conn) do
    conn |> put_flash(:error, "Usuário ou senha inválidos.") |> redirect(to: ~p"/admin/login")
  end

  # Revoga o token e desconecta as LiveViews associadas à sessão.
  defp revoke_session(conn) do
    Admin.end_session(get_session(conn, :admin_token))

    if topic = get_session(conn, :live_socket_id) do
      PortfolioWeb.Endpoint.broadcast(topic, "disconnect", %{})
    end
  end
end
