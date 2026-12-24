defmodule PortfolioWeb.PageHTML do
  @moduledoc """
  Carrega os templates em `page_html` usados pelo `PageController`.
  """
  use PortfolioWeb, :html

  embed_templates "page_html/*"
end
