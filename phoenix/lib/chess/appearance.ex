defmodule Chess.Appearance do
  @moduledoc "Per-browser display preferences: light or dark, and which board theme."

  use Ash.Domain, otp_app: :chess

  alias Chess.Appearance.Preference

  resources do
    resource Preference do
      define :get_preference, action: :read, get_by: [:browser_id], not_found_error?: false
      define :save_preference, action: :save, args: [:browser_id]
    end
  end

  @spec for_browser(String.t()) :: Preference.t()
  def for_browser(browser_id) do
    get_preference!(browser_id) ||
      struct!(Preference, browser_id: browser_id, board_theme: :classic, color_mode: :system)
  end

  @doc "Saves one changed field. Unknown values come from the client and are rejected by the resource."
  @spec change(Preference.t(), %{optional(:board_theme) => term, optional(:color_mode) => term}) ::
          {:ok, Preference.t()} | {:error, term}
  def change(%Preference{} = current, patch) do
    attrs = Map.merge(%{board_theme: current.board_theme, color_mode: current.color_mode}, patch)
    save_preference(current.browser_id, attrs)
  end
end
