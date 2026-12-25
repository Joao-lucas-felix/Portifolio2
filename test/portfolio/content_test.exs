defmodule Portfolio.ContentTest do
  use Portfolio.DataCase, async: true

  alias Portfolio.Content
  alias Portfolio.Content.Entry

  @attrs %{
    "title" => "Projeto de escrita",
    "slug" => "projeto-de-escrita",
    "description" => "Uma breve descrição.",
    "category" => "writing"
  }

  test "stores drafts and preserves the original Markdown and optional links" do
    markdown = "    código\r\n\r\n# Título  \r\n"

    attrs =
      Map.merge(@attrs, %{
        "body_markdown" => markdown,
        "repository_url" => "https://example.com/repo",
        "demo_url" => "https://example.com/demo",
        "status" => "published",
        "published_at" => DateTime.utc_now()
      })

    assert {:ok, %Entry{id: id}} = Content.create_entry(attrs)

    assert %Entry{
             title: "Projeto de escrita",
             description: "Uma breve descrição.",
             category: :writing,
             status: :draft,
             published_at: nil,
             body_markdown: ^markdown,
             repository_url: "https://example.com/repo",
             demo_url: "https://example.com/demo"
           } = draft = Content.get_entry!(id)

    assert {:ok, %Entry{body_markdown: "  \n", repository_url: nil, status: :draft}} =
             Content.update_entry(draft, %{
               "body_markdown" => "  \n",
               "repository_url" => "",
               "status" => "published"
             })
  end

  test "validates required attributes, slug, category and URLs" do
    assert {:error, changeset} = Content.create_entry(%{})
    assert %{title: [_], slug: [_], description: [_], category: [_]} = errors_on(changeset)

    attrs =
      Map.merge(@attrs, %{
        "slug" => "Slug inválido",
        "category" => "other",
        "repository_url" => "javascript:alert(1)",
        "demo_url" => "/relative"
      })

    assert {:error, changeset} = Content.create_entry(attrs)
    assert %{slug: [_], category: [_], repository_url: [_], demo_url: [_]} = errors_on(changeset)

    assert {:ok, _} = Content.create_entry(@attrs)
    assert {:error, changeset} = Content.create_entry(@attrs)
    assert %{slug: [_]} = errors_on(changeset)
  end

  test "public queries follow publication and ignore drafts, even after a repeated transition" do
    assert {:ok, entry} = Content.create_entry(@attrs)
    assert {:ok, other} = Content.create_entry(%{@attrs | "slug" => "outro-projeto"})
    assert Enum.sort(Enum.map(Content.list_entries(), & &1.id)) == Enum.sort([entry.id, other.id])
    assert Content.list_published_entries() == []
    assert Content.get_published_entry_by_slug(entry.slug) == nil

    assert {:ok, %Entry{status: :published, published_at: %DateTime{} = published_at} = published} =
             Content.publish_entry(entry)

    assert {:ok, %Entry{published_at: ^published_at}} = Content.publish_entry(entry)
    assert Content.list_published_entries() == [published]
    assert Content.get_published_entry_by_slug(entry.slug) == published
    assert Content.get_published_entry_by_slug(other.slug) == nil

    assert {:ok, %Entry{status: :draft, published_at: nil}} = Content.unpublish_entry(entry)
    assert {:ok, %Entry{status: :draft, published_at: nil}} = Content.unpublish_entry(published)
    assert Content.list_published_entries() == []
    assert Content.get_published_entry_by_slug(entry.slug) == nil
  end

  test "public queries exclude entries with future publication timestamps" do
    assert {:ok, entry} = Content.create_entry(@attrs)

    entry
    |> Entry.publication_changeset(:published, DateTime.add(DateTime.utc_now(), 1, :day))
    |> Repo.update!()

    assert Content.list_published_entries() == []
    assert Content.get_published_entry_by_slug(entry.slug) == nil
  end
end
