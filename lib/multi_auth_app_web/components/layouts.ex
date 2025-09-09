defmodule MultiAuthAppWeb.Layouts do
  use MultiAuthAppWeb, :html

  embed_templates "layouts/*"

  def flash_group(assigns) do
    ~H"""
    <div id="flash-group">
      <div
        :if={msg = Phoenix.Flash.get(@flash, :info)}
        class="bg-green-100 border border-green-400 text-green-700 px-4 py-3 rounded mb-4"
      >
        {msg}
      </div>
      <div
        :if={msg = Phoenix.Flash.get(@flash, :error)}
        class="bg-red-100 border border-red-400 text-red-700 px-4 py-3 rounded mb-4"
      >
        {msg}
      </div>
    </div>
    """
  end

  def theme_toggle(assigns) do
    ~H"""
    <div class="flex items-center gap-4 font-semibold leading-6 text-zinc-900">
      <button
        type="button"
        class="flex items-center gap-2 text-xs rounded-lg px-2 py-1 hover:bg-zinc-100"
      >
        <span class="hero-computer-desktop-micro size-4 opacity-75 hover:opacity-100"></span>
        <span class="sr-only sm:not-sr-only">System</span>
      </button>
      <button
        type="button"
        class="flex items-center gap-2 text-xs rounded-lg px-2 py-1 hover:bg-zinc-100"
      >
        <span class="hero-sun-micro size-4 opacity-75 hover:opacity-100"></span>
        <span class="sr-only sm:not-sr-only">Light</span>
      </button>
      <button
        type="button"
        class="flex items-center gap-2 text-xs rounded-lg px-2 py-1 hover:bg-zinc-100"
      >
        <span class="hero-moon-micro size-4 opacity-75 hover:opacity-100"></span>
        <span class="sr-only sm:not-sr-only">Dark</span>
      </button>
    </div>
    """
  end
end
