defmodule PortfolioWeb.Markdown do
  @moduledoc "Renderização de Markdown para o painel e o portfólio público."

  # Retorna HTML seguro para HEEx e exibe o texto escapado se a renderização falhar.
  def render(nil), do: ""

  def render(markdown) when is_binary(markdown) do
    case MDEx.to_html(markdown,
           render: [escape: true],
           sanitize: MDEx.Document.default_sanitize_options()
         ) do
      {:ok, html} -> Phoenix.HTML.raw(html)
      {:error, _reason} -> Phoenix.HTML.html_escape(markdown)
    end
  end
end
