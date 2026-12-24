defmodule PortfolioWeb.ConnCase do
  @moduledoc """
  Prepara testes HTTP com `Phoenix.ConnTest` e isola o acesso ao banco pelo sandbox do Ecto.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      @endpoint PortfolioWeb.Endpoint

      use PortfolioWeb, :verified_routes

      import Plug.Conn
      import Phoenix.ConnTest
      import PortfolioWeb.ConnCase
    end
  end

  setup tags do
    Portfolio.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
