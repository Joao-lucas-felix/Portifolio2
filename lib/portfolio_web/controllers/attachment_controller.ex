defmodule PortfolioWeb.AttachmentController do
  use PortfolioWeb, :controller

  alias Portfolio.{Admin, Content}
  alias Portfolio.Content.Attachments

  # Autoriza cada download pela sessão atual ou pela publicação vigente da entrada.
  def show(conn, %{"id" => id}) do
    admin? = Admin.active_session?(get_session(conn, :admin_token))
    conn = put_resp_header(conn, "cache-control", "private, no-store")

    with %Content.Attachment{} = attachment <- Content.get_downloadable_attachment(id, admin?),
         path = Attachments.path(attachment),
         true <- File.regular?(path) do
      send_download(conn, {:file, path},
        filename: attachment.filename,
        content_type: attachment.content_type
      )
    else
      _unavailable -> send_resp(conn, :not_found, "")
    end
  end
end
