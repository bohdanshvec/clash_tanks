
require "test_helper"

class Games::ImagePreloadAssetsTest < ActiveSupport::TestCase
  setup do
    @player = create_player
    @opponent = create_player

    @own_nation = Nation.find_or_create_by!(code: "usa") do |nation|
      nation.name = "USA"
    end

    @opponent_nation = Nation.find_or_create_by!(code: "germany") do |nation|
      nation.name = "Germany"
    end

    @own_hq = create_headquarters_card(nation: @own_nation)
    @opponent_hq = create_headquarters_card(nation: @opponent_nation)

    @own_card = create_order_card(@own_nation)
    @opponent_card = create_order_card(@opponent_nation)
    @opponent_catalog_card = create_order_card(@opponent_nation)

    own_deck = create_deck(
      player: @player,
      nation: @own_nation,
      headquarters_card: @own_hq
    )

    opponent_deck = create_deck(
      player: @opponent,
      nation: @opponent_nation,
      headquarters_card: @opponent_hq
    )

    @game = Game.create!(status: "started")

    @game.game_players.create!(
      player: @player,
      nation: @own_nation,
      deck: own_deck,
      headquarters_card: @own_hq
    )

    @game.game_players.create!(
      player: @opponent,
      nation: @opponent_nation,
      deck: opponent_deck,
      headquarters_card: @opponent_hq
    )

    @game.update!(
      state: {
        "players" => {
          @player.id.to_s => {
            "deck" => [
              { "card_id" => @own_card.id }
            ]
          },
          @opponent.id.to_s => {
            "deck" => [
              { "card_id" => @opponent_card.id }
            ]
          }
        }
      }
    )
  end

  test "preloads only remaining cards from the current player's deck" do
    assets = preload_assets

    own_urls = assets.fetch(:own)

    assert_includes own_urls, card_face_url(@own_card)
    refute_includes own_urls, card_face_url(@opponent_card)
  end

  test "preloads the opponent nation's catalog without reading opponent deck composition" do
    assets = preload_assets

    opponent_urls = assets.fetch(:opponent)

    assert_includes opponent_urls, card_face_url(@opponent_catalog_card)
    assert_includes opponent_urls, card_face_url(@opponent_card)
    refute_includes opponent_urls, card_face_url(@own_card)
  end

  test "does not expose card IDs in preload data" do
    assets = preload_assets

    serialized_assets = assets.to_json

    refute_includes serialized_assets, @opponent_card.id.to_s
    refute_includes serialized_assets, @opponent_catalog_card.id.to_s
  end

  test "removes duplicate image URLs" do
    assets = preload_assets

    assert_equal assets.fetch(:own).uniq, assets.fetch(:own)
    assert_equal assets.fetch(:opponent).uniq, assets.fetch(:opponent)
  end

  def preload_assets
    asset_helpers = Object.new

    asset_helpers.define_singleton_method(:asset_path) do |path|
      "/assets/#{path}"
    end

    Games::ImagePreloadAssets.call(
      game: @game,
      player_id: @player.id,
      asset_helpers: asset_helpers
    )
  end

  private

  def card_face_url(card)
    helper = Class.new do
      include CardAssetsHelper
    end.new

    path = helper.card_image_path(
      nation: card.nation.code,
      display: "card",
      type: card.card_type,
      code: card.code
    )

    "/assets/#{path}"
  end

  def create_order_card(nation)
    Card.create!(
      nation: nation,
      name: "Test Order",
      code: "#{nation.code}_order_#{SecureRandom.hex(6)}",
      card_type: "order",
      weight: 1,
      price: 1
    )
  end
end