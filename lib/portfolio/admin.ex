defmodule Portfolio.Admin do
  @moduledoc "Verifica as credenciais e gerencia sessões administrativas."

  import Ecto.Query
  alias Portfolio.Repo

  # Verifica a senha pelo hash configurado e compara as credenciais em tempo constante.
  def authenticate?(username, password) when is_binary(username) and is_binary(password) do
    with {expected, hash} when is_binary(expected) and expected != "" and is_binary(hash) <-
           Application.get_env(:portfolio, :admin_credentials),
         ["pbkdf2-sha256", salt, digest] <- String.split(hash, "$", parts: 3),
         {:ok, <<salt::binary-size(16)>>} <- Base.url_decode64(salt, padding: false),
         {:ok, <<digest::binary-size(32)>>} <- Base.url_decode64(digest, padding: false) do
      password_matches = Plug.Crypto.secure_compare(derive(password, salt), digest)
      Plug.Crypto.secure_compare(username, expected) and password_matches
    else
      _ -> false
    end
  end

  # Rejeita parâmetros que não sejam texto.
  def authenticate?(_, _), do: false

  # Gera um hash de senha com salt aleatório para ADMIN_PASSWORD_HASH.
  def hash_password(password) do
    salt = :crypto.strong_rand_bytes(16)
    Enum.join(["pbkdf2-sha256", encode(salt), encode(derive(password, salt))], "$")
  end

  # Cria uma sessão de oito horas e remove sessões expiradas.
  def start_session do
    token = encode(:crypto.strong_rand_bytes(32))
    now = NaiveDateTime.utc_now(:second)
    expires_at = NaiveDateTime.add(now, 8, :hour)

    Repo.transaction(fn ->
      Repo.delete_all(from(s in "admin_sessions", where: s.expires_at <= ^now))

      Repo.insert_all("admin_sessions", [%{token_hash: token_hash(token), expires_at: expires_at}])

      token
    end)
  end

  # Confere a validade do token no banco, incluindo expiração e revogação.
  def active_session?(token) when is_binary(token) do
    now = NaiveDateTime.utc_now(:second)
    Repo.exists?(from(s in session_query(token), where: s.expires_at > ^now))
  end

  # Rejeita sessões sem token.
  def active_session?(_), do: false

  # Revoga a sessão correspondente ao token.
  def end_session(token) when is_binary(token), do: Repo.delete_all(session_query(token))

  # Permite encerrar uma sessão que já esteja ausente.
  def end_session(_), do: :ok

  # Localiza a sessão pelo resumo do token.
  defp session_query(token) do
    from(s in "admin_sessions", where: s.token_hash == ^token_hash(token))
  end

  # Deriva a chave usando PBKDF2-HMAC-SHA256 da OTP.
  defp derive(password, salt), do: :crypto.pbkdf2_hmac(:sha256, password, salt, 600_000, 32)

  # Resume o token antes de armazená-lo.
  defp token_hash(token), do: :crypto.hash(:sha256, token)

  # Codifica os valores binários para uso no cookie ou na configuração.
  defp encode(value), do: Base.url_encode64(value, padding: false)
end
