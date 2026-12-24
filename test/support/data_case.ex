defmodule Portfolio.DataCase do
  @moduledoc """
  Prepara testes da camada de dados com o sandbox do Ecto, que reverte as alterações ao fim de cada teste.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      alias Portfolio.Repo

      import Ecto
      import Ecto.Changeset
      import Ecto.Query
      import Portfolio.DataCase
    end
  end

  setup tags do
    Portfolio.DataCase.setup_sandbox(tags)
    :ok
  end

  @doc """
  Configura o sandbox. Testes síncronos compartilham a conexão com outros processos.
  """
  def setup_sandbox(tags) do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Portfolio.Repo, shared: not tags[:async])
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
  end

  @doc """
  Converte os erros de um changeset em um mapa de mensagens por campo.
  """
  def errors_on(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {message, opts} ->
      Regex.replace(~r"%{(\w+)}", message, fn _, key ->
        opts |> Keyword.get(String.to_existing_atom(key), key) |> to_string()
      end)
    end)
  end
end
