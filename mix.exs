defmodule ProjectionDemos.MixProject do
  use Mix.Project

  def project do
    [
      app: :projection_demos,
      version: "0.1.0",
      elixir: "~> 1.19",
      start_permanent: Mix.env() == :prod,
      compilers: Mix.compilers() ++ [:projection_codegen, :projection_ui_host],
      deps: deps()
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {ProjectionDemos.Application, []}
    ]
  end

  defp deps do
    [
      {:projection, path: "../projection"},
      {:nx, "~> 0.10"},
      {:axon, "~> 0.8"},
      {:exla, "~> 0.10"},
      {:jason, "~> 1.4"}
    ]
  end
end
