
module Games
  class ImagePreloadAssets
    include CardAssetsHelper
    include AbilityPresentationHelper

    def self.call(
      game:,
      player_id:,
      asset_helpers: ActionController::Base.helpers
    )
      new(
        game: game,
        player_id: player_id,
        asset_helpers: asset_helpers
      ).call
    end

    def initialize(game:, player_id:, asset_helpers:)
      @game = game
      @player_id = player_id.to_s
      @asset_helpers = asset_helpers
    end

    def call
      {
        own: own_deck_urls,
        opponent: opponent_nation_urls
      }
    end

    private

    def own_deck_urls
      player_state = @game.state.dig("players", @player_id)
      return [] unless player_state

      card_ids = Array(player_state["deck"]).filter_map do |entry|
        entry["card_id"] if entry.is_a?(Hash)
      end.uniq

      cards = Card.includes(
        :nation,
        :technique,
        :platoon,
        card_abilities: :ability
      ).where(id: card_ids)

      urls = []

      cards.each do |card|
        add_card_face(urls, card)
        add_card_border(urls, card, display: "hand")
        add_field_assets(urls, card)
        add_ability_icons(urls, card)
      end

      urls.uniq
    end

    def opponent_nation_urls
      opponent = @game.game_players
        .includes(:nation)
        .find { |game_player| game_player.player_id.to_s != @player_id }

      return [] unless opponent

      cards = Card.includes(
        :nation,
        :technique,
        :platoon,
        card_abilities: :ability
      ).where(nation_id: opponent.nation_id)

      urls = []

      cards.each do |card|
        add_card_face(urls, card)

        if card.card_type == "order"
          add_card_border(urls, card, display: "deck")
        else
          add_field_assets(urls, card)
        end

        add_ability_icons(urls, card)
      end

      urls.uniq
    end

    def add_card_face(urls, card)
      add_url(
        urls,
        card_image_path(
          nation: card.nation.code,
          display: "card",
          type: card.card_type,
          code: card.code
        )
      )
    end

    def add_card_border(urls, card, display:)
      variant =
        case card.card_type
        when "technique"
          "ability" if card.card_abilities.any?
        when "platoon"
          card.platoon&.firepower.to_i.positive? ? "attack" : "defense"
        end

      add_url(
        urls,
        card_border_path(
          nation: card.nation.code,
          display: display,
          type: card.card_type,
          variant: variant
        )
      )
    end

    def add_field_assets(urls, card)
      return if card.card_type == "order"

      add_url(
        urls,
        card_image_path(
          nation: card.nation.code,
          display: "field",
          type: card.card_type,
          code: card.code
        )
      )

      variant =
        if card.card_type == "platoon"
          card.platoon&.firepower.to_i.positive? ? "attack" : "defense"
        end

      add_url(
        urls,
        card_border_path(
          nation: card.nation.code,
          display: "field",
          type: card.card_type,
          variant: variant
        )
      )
    end

    def add_ability_icons(urls, card)
      return unless card.card_type == "technique"

      card.card_abilities.each do |card_ability|
        code = card_ability.ability.code

        %w[card field].each do |display|
          path = ability_icon_path(
            code: code,
            display: display
          )

          add_url(urls, path) if path.present?
        end
      end
    end

    def add_url(urls, path)
      return if path.blank?

      urls << @asset_helpers.asset_path(path)
    end
  end
end
