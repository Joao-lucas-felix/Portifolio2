defmodule PortfolioWeb.MarkdownTest do
  use ExUnit.Case, async: true

  alias PortfolioWeb.Markdown

  test "preserva links seguros e exibe código como texto" do
    html =
      render("""
      [Projeto](https://example.com)

      ```html
      <div>exemplo</div>
      ```
      """)

    assert html =~ ~s(href="https://example.com")
    assert html =~ "<pre><code"
    assert html =~ "&lt;div&gt;exemplo&lt;/div&gt;"
  end

  test "scripts e URLs inseguras não geram elementos executáveis" do
    html =
      render("""
      <script>alert(1)</script>

      [Link inseguro](javascript:alert%281%29)
      ![Imagem insegura](data:text/html,example)
      """)

    refute html =~ "<script"
    refute html =~ ~r/(href|src)="(?:javascript|data):/i
    assert html =~ "Link inseguro"
  end

  # Converte o retorno seguro do renderizador em HTML para inspeção nos testes.
  defp render(markdown), do: markdown |> Markdown.render() |> Phoenix.HTML.safe_to_string()
end
