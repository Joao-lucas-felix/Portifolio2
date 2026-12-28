defmodule Portfolio.Content.Attachments do
  @moduledoc "Valida, armazena e reconcilia anexos locais."

  alias Portfolio.Content.{Attachment, Entry}
  alias Portfolio.Repo
  import Bitwise
  import Ecto.Query
  import Ecto.Changeset

  @max_bytes 10 * 1024 * 1024
  @formats %{
    ".pdf" => "application/pdf",
    ".png" => "image/png",
    ".jpg" => "image/jpeg",
    ".jpeg" => "image/jpeg",
    ".gif" => "image/gif",
    ".webp" => "image/webp",
    ".mp3" => "audio/mpeg",
    ".wav" => "audio/wav"
  }

  # Configura a seleção de arquivos com os mesmos limites usados no armazenamento.
  def upload_options, do: [accept: Map.keys(@formats), max_file_size: @max_bytes]

  # Lista os anexos da entrada na ordem em que foram incluídos.
  def list(%Entry{id: entry_id}) do
    Repo.all(
      from attachment in Attachment,
        where: attachment.entry_id == ^entry_id,
        order_by: [attachment.inserted_at, attachment.id]
    )
  end

  # Retira o acesso ao anexo da entrada e deixa o arquivo para a limpeza de órfãos.
  def remove(%Entry{id: entry_id}, id) do
    with {:ok, id} <- cast_id(id),
         %Attachment{} = attachment <- Repo.get_by(Attachment, id: id, entry_id: entry_id) do
      Repo.delete(attachment, allow_stale: true)
    else
      _missing -> {:error, :not_found}
    end
  end

  # Armazena um upload usando o mesmo UUID a cada tentativa da operação.
  def store(%Entry{id: entry_id}, id, %Plug.Upload{filename: filename, path: source})
      when not is_nil(entry_id) do
    with {:ok, id} <- cast_id(id),
         {:ok, expected_type} <- filename_type(filename),
         {:ok, data} <- read_upload(source),
         ^expected_type <- detect_type(data) do
      attachment = %Attachment{
        id: id,
        entry_id: entry_id,
        filename: filename,
        content_type: expected_type,
        byte_size: byte_size(data)
      }

      serialized(fn -> persist(attachment, data) end)
    else
      {:error, _reason} = error -> error
      _type -> {:error, :invalid_format}
    end
  end

  # Converte UUIDs textuais e impede que o identificador represente um caminho.
  def cast_id(id) when is_binary(id) and byte_size(id) == 36 do
    case Ecto.UUID.cast(id) do
      {:ok, id} -> {:ok, id}
      :error -> {:error, :invalid_id}
    end
  end

  # Rejeita identificadores que não são UUIDs textuais.
  def cast_id(_id), do: {:error, :invalid_id}

  # Resolve o caminho privado a partir do identificador persistido.
  def path(%Attachment{id: id}), do: Path.join(root(), id)

  # Remove temporários e anexos sem registro, retornando a quantidade removida.
  def cleanup_orphans do
    serialized(fn ->
      case File.ls(root()) do
        {:ok, files} -> Enum.reduce_while(files, {:ok, 0}, &remove_orphan/2)
        {:error, :enoent} -> {:ok, 0}
        {:error, reason} -> {:error, reason}
      end
    end)
  end

  # Verifica o nome e retorna o MIME associado à extensão permitida.
  defp filename_type(filename) do
    if byte_size(filename) <= 255 and String.valid?(filename) and
         not String.contains?(filename, ["/", "\\"]) and
         not Regex.match?(~r/[\x00-\x1F\x7F]/, filename) do
      case Map.fetch(@formats, filename |> Path.extname() |> String.downcase()) do
        {:ok, type} -> {:ok, type}
        :error -> {:error, :invalid_format}
      end
    else
      {:error, :invalid_filename}
    end
  end

  # Lê até um byte além do limite para identificar arquivos grandes sem carregá-los inteiros.
  defp read_upload(source) do
    case File.open(source, [:read, :binary], &IO.binread(&1, @max_bytes + 1)) do
      {:ok, data} when is_binary(data) and byte_size(data) <= @max_bytes -> {:ok, data}
      {:ok, data} when is_binary(data) -> {:error, :too_large}
      {:ok, :eof} -> {:error, :invalid_format}
      {:ok, {:error, reason}} -> {:error, reason}
      {:error, reason} -> {:error, reason}
    end
  end

  # Identifica o formato pelo cabeçalho, sem confiar no MIME enviado pelo cliente.
  defp detect_type(<<137, "PNG\r\n", 26, "\n", _::binary>>), do: "image/png"

  # Identifica o marcador inicial de uma imagem JPEG.
  defp detect_type(<<255, 216, 255, _::binary>>), do: "image/jpeg"

  # Reconhece as duas versões de cabeçalho GIF.
  defp detect_type(<<"GIF", version::binary-size(3), _::binary>>) when version in ["87a", "89a"],
    do: "image/gif"

  # Identifica imagens WebP no contêiner RIFF.
  defp detect_type(<<"RIFF", _::binary-size(4), "WEBP", _::binary>>), do: "image/webp"

  # Identifica áudio WAV no contêiner RIFF.
  defp detect_type(<<"RIFF", _::binary-size(4), "WAVE", _::binary>>), do: "audio/wav"

  # Reconhece MP3 pela tag inicial ID3 ou pelo sincronismo de um quadro Layer III.
  defp detect_type(<<"ID3", version, _::binary>>) when version in 2..4, do: "audio/mpeg"

  # Exige uma versão MPEG válida e Layer III para arquivos sem tag ID3.
  defp detect_type(<<255, header, _::binary>>)
       when (header &&& 0xE6) == 0xE2 and (header &&& 0x18) != 0x08,
       do: "audio/mpeg"

  # Identifica o cabeçalho PDF.
  defp detect_type(<<"%PDF-", _::binary>>), do: "application/pdf"

  # Indica que o cabeçalho não corresponde a um formato permitido.
  defp detect_type(_data), do: nil

  # Usa um bloqueio transacional compartilhado pelas gravações e pela limpeza.
  defp serialized(operation) do
    Repo.transact(fn ->
      Repo.query!("SELECT pg_advisory_xact_lock(402618963)")
      operation.()
    end)
  end

  # Cria o registro e grava o arquivo antes do commit, ou verifica uma tentativa repetida.
  defp persist(attachment, data) do
    case Repo.get(Attachment, attachment.id) do
      nil ->
        changeset = attachment |> change() |> foreign_key_constraint(:entry_id)

        with {:ok, saved} <- Repo.insert(changeset),
             :ok <- write_file(path(saved), data) do
          {:ok, saved}
        end

      saved ->
        verify_retry(saved, attachment, data)
    end
  end

  # Aceita novamente apenas o mesmo arquivo para a mesma entrada e nome.
  defp verify_retry(saved, attachment, data) do
    fields = [:entry_id, :filename, :content_type, :byte_size]

    with true <- Map.take(saved, fields) == Map.take(attachment, fields),
         {:ok, ^data} <- File.read(path(saved)) do
      {:ok, saved}
    else
      {:error, reason} -> {:error, reason}
      _conflict -> {:error, :attachment_conflict}
    end
  end

  # Escreve em um temporário no mesmo diretório e só então move para o nome final.
  defp write_file(path, data) do
    temporary = path <> ".part"

    with :ok <- File.mkdir_p(root()),
         :ok <- File.write(temporary, data),
         :ok <- File.rename(temporary, path) do
      :ok
    else
      {:error, _reason} = error ->
        File.rm(temporary)
        error
    end
  end

  # Preserva nomes desconhecidos e arquivos com registro ativo.
  defp remove_orphan(filename, {:ok, count} = result) do
    id = String.replace_suffix(filename, ".part", "")

    with {:ok, ^id} <- cast_id(id),
         true <- filename != id or is_nil(Repo.get(Attachment, id)) do
      case File.rm(Path.join(root(), filename)) do
        :ok -> {:cont, {:ok, count + 1}}
        {:error, :enoent} -> {:cont, result}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    else
      _keep -> {:cont, result}
    end
  end

  # Usa o diretório configurado ou o caminho privado padrão.
  defp root, do: Application.get_env(:portfolio, :attachments_root, "storage/attachments")
end
