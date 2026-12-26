defmodule PortfolioWeb.AdminAuthTest do
  use PortfolioWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Portfolio.Admin

  setup do
    old_credentials = Application.get_env(:portfolio, :admin_credentials)

    Application.put_env(
      :portfolio,
      :admin_credentials,
      {"editor", Admin.hash_password("test password")}
    )

    on_exit(fn -> Application.put_env(:portfolio, :admin_credentials, old_credentials) end)
  end

  test "redirects unauthenticated requests to the login form", %{conn: conn} do
    assert redirected_to(get(conn, ~p"/admin")) == ~p"/admin/login"
    assert redirected_to(delete(conn, ~p"/admin/logout")) == ~p"/admin/login"
    assert {:error, {:redirect, %{to: "/admin/login"}}} = live(conn, ~p"/admin")
  end

  test "rejects invalid credentials", %{conn: conn} do
    conn = log_in(conn, "incorrect")
    assert redirected_to(conn) == ~p"/admin/login"
    refute get_session(conn, :admin_token)
  end

  test "renews the session and revokes it at logout", %{conn: conn} do
    conn = conn |> init_test_session(%{previous: "value"}) |> log_in()
    assert redirected_to(conn) == ~p"/admin"
    refute get_session(conn, :previous)
    token = get_session(conn, :admin_token)

    assert {:ok, view, _html} = conn |> recycle() |> live(~p"/admin")
    assert has_element?(view, "#admin-logout-form")

    logged_out = conn |> recycle() |> delete(~p"/admin/logout")
    assert redirected_to(logged_out) == ~p"/admin/login"

    replay = build_conn() |> init_test_session(%{admin_token: token}) |> get(~p"/admin")
    assert redirected_to(replay) == ~p"/admin/login"
  end

  test "rejects events from a LiveView after the session is revoked", %{conn: conn} do
    conn = log_in(conn)
    token = get_session(conn, :admin_token)
    assert {:ok, view, _html} = conn |> recycle() |> live(~p"/admin")

    Admin.end_session(token)

    assert {:error, {:redirect, %{to: "/admin/login"}}} = render_hook(view, "attempt_update")
  end

  # Submete o formulário de entrada com as credenciais do teste.
  defp log_in(conn, password \\ "test password") do
    post(conn, ~p"/admin/login", %{"admin" => %{"username" => "editor", "password" => password}})
  end
end
