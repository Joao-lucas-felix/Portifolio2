defmodule PortfolioWeb.ErrorHTML do
  @moduledoc """
  Renderiza erros de requisições HTML a partir do nome do template.
  """
  use PortfolioWeb, :html

  def render(template, _assigns) do
    Phoenix.Controller.status_message_from_template(template)
  end
end
