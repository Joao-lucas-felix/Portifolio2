defmodule PortfolioWeb.ErrorJSON do
  @moduledoc """
  Renderiza erros de requisições JSON a partir do nome do template.
  """

  def render(template, _assigns) do
    %{errors: %{detail: Phoenix.Controller.status_message_from_template(template)}}
  end
end
