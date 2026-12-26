defmodule PortfolioWeb.AdminLive do
  use PortfolioWeb, :live_view

  # Prepara o formulário de saída para a sessão autorizada.
  def mount(_params, _session, socket) do
    {:ok, assign(socket, :logout_form, to_form(%{}, as: :logout))}
  end

  # Renderiza o formulário de encerramento da sessão administrativa.
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <section id="admin-home" class="space-y-6">
        <h1 class="text-2xl font-semibold">Área administrativa</h1>
        <.form for={@logout_form} id="admin-logout-form" action={~p"/admin/logout"} method="delete">
          <button
            id="admin-logout-submit"
            type="submit"
            class="rounded-lg border px-4 py-2 transition hover:bg-zinc-500/10"
          >
            Sair
          </button>
        </.form>
      </section>
    </Layouts.app>
    """
  end
end
