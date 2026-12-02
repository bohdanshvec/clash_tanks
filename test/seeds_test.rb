require "test_helper"

class SeedsTest < ActiveSupport::TestCase
  setup do
    load Rails.root.join("db/seeds.rb")
  end

  test "creates base game content" do
    assert_equal 3, Nation.count
    assert_equal 4, Ability.count
    assert_equal 45, Card.count
    assert_equal 30, Technique.count
    assert_equal 6, Platoon.count
    assert_equal 3, Headquarters.count
    assert_equal 12, CardAbility.count
  end

  test "creates all nations" do
    assert_equal %w[germany usa ussr], Nation.order(:code).pluck(:code)
  end

  test "creates all abilities" do
    assert_equal(
      %w[
        damage_technique
        draw_cards
        headquarters_defender
        technique_defender
      ],
      Ability.order(:code).pluck(:code)
    )
  end

  test "creates three headquarters" do
    assert_equal 3, Card.where(card_type: "headquarters").count
    assert_equal 3, Headquarters.count
  end

  test "creates thirty techniques" do
    assert_equal 30, Card.where(card_type: "technique").count
    assert_equal 30, Technique.count
  end

  test "creates six orders" do
    assert_equal 6, Card.where(card_type: "order").count
  end

  test "creates six platoons" do
    assert_equal 6, Card.where(card_type: "platoon").count
    assert_equal 6, Platoon.count
  end

  test "creates six card abilities" do
    assert_equal 12, CardAbility.count
  end

  test "creates thirty techniques" do
    assert_equal(
      { "germany" => 10, "usa" => 10, "ussr" => 10 },
      Card.joins(:nation)
          .where(card_type: "technique")
          .group("nations.code")
          .count
    )
  end

  test "seed is idempotent" do
    assert_nothing_raised do
      load Rails.root.join("db/seeds.rb")
    end

    assert_equal 3, Nation.count
    assert_equal 4, Ability.count
    assert_equal 45, Card.count
    assert_equal 30, Technique.count
    assert_equal 6, Platoon.count
    assert_equal 3, Headquarters.count
    assert_equal 12, CardAbility.count
  end

  test "creates permanent AI player and three complete AI decks" do
    ai_player = Player.find_by!(ai: true)

    assert_equal AiPlayers::Setup::AI_EMAIL, ai_player.email
    assert_equal 3, ai_player.decks.count
    assert_equal [67, 73, 78], ai_player.decks.map(&:weight).sort

    ai_player.decks.each do |deck|
      assert deck.complete?
      assert_equal 15, deck.card_count
    end
  end

  test "does not create duplicate AI player or decks when seeds run repeatedly" do
    assert_no_difference -> { Player.where(ai: true).count } do
      assert_no_difference -> {
        Deck.joins(:player).where(players: { ai: true }).count
      } do
        load Rails.root.join("db/seeds.rb")
      end
    end
  end

  test "assigns technique defender to three light tanks" do
    %w[germany_pz_i usa_t_1 ussr_t_26].each do |code|
      card = Card.find_by!(code: code)

      assert_equal(
        ["technique_defender"],
        card.card_abilities.joins(:ability).pluck("abilities.code")
      )
    end
  end
end
