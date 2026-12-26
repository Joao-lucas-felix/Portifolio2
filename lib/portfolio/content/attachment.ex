defmodule Portfolio.Content.Attachment do
  use Ecto.Schema

  @primary_key {:id, :binary_id, autogenerate: false}
  schema "attachments" do
    belongs_to :entry, Portfolio.Content.Entry
    field :filename, :string
    field :content_type, :string
    field :byte_size, :integer
    timestamps(type: :utc_datetime)
  end
end
