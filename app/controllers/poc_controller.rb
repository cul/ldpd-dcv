# frozen_string_literal: true

# Proof of concept page for ViewComponent translation sidecar files.
class PocController < ApplicationController
  # GET /:locale/poc
  def show
    @subsites = Subsite.includes(:pages).order(:key)
  end
end
