defmodule PortfolioWeb.Gettext do
  @moduledoc """
  Backend Gettext que compila as traduções da interface web.
  """
  use Gettext.Backend, otp_app: :portfolio
end
