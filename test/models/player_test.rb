require "test_helper"

class PlayerTest < ActiveSupport::TestCase
	test "has many decks" do
		player = create_player
		nation = Nation.create!(name: "СССР", code: "ussr")

		deck = create_deck(
		  player: player,
		  nation: nation,
		  name: "Основная колода"
		)

		assert_includes player.decks, deck
	end

  test "statistics leaders rank players by Bayesian win rate" do
    strong_player = create_player(email: "strong@example.com")
    strong_player.update!(
      battles_count: 50,
      wins_count: 40,
      losses_count: 10
    )

    perfect_player = create_player(email: "perfect@example.com")
    perfect_player.update!(
      battles_count: 10,
      wins_count: 10,
      losses_count: 0
    )

    balanced_player = create_player(email: "balanced@example.com")
    balanced_player.update!(
      battles_count: 20,
      wins_count: 10,
      losses_count: 10
    )

    lower_wins_player = create_player(email: "lower@example.com")
    lower_wins_player.update!(
      battles_count: 10,
      wins_count: 5,
      losses_count: 5
    )

    insufficient_player = create_player(email: "insufficient@example.com")
    insufficient_player.update!(
      battles_count: 2,
      wins_count: 2,
      losses_count: 0
    )

    guest_player = create_player(email: "guest@example.com")
    guest_player.update!(
      guest: true,
      battles_count: 100,
      wins_count: 100
    )

    ai_player = create_player(email: "ai@example.com")
    ai_player.update!(
      ai: true,
      battles_count: 100,
      wins_count: 100
    )

    assert_equal(
      [
        strong_player,
        perfect_player,
        balanced_player,
        lower_wins_player
      ],
      Player.statistics_leaders.to_a
    )
  end

  test "accepts valid email" do
    player = Player.new(
      email: "player@example.com",
      password: "password"
    )

    assert player.valid?
  end

  test "rejects invalid email" do
    player = Player.new(
      email: "invalid-email",
      password: "password"
    )

    assert_not player.valid?
    assert player.errors[:email].present?
  end

  test "normalizes email" do
    player = Player.create!(
      email: "  Player@Example.COM  ",
      password: "password"
    )

    assert_equal "player@example.com", player.email
  end

  test "rejects duplicate email" do
    create_player(email: "player@example.com")

    duplicate = Player.new(
      email: "player@example.com",
      password: "password"
    )

    assert_not duplicate.valid?
    assert duplicate.errors[:email].present?
  end

  test "rejects password shorter than 8 characters" do
    player = Player.new(
      email: "player@example.com",
      password: "1234567"
    )

    assert_not player.valid?
    assert player.errors[:password].present?
  end
  
	test "existing player with short password can still authenticate" do
		player = Player.new(
		  email: "legacy@example.com",
		  password_digest: BCrypt::Password.create("1234567")
		)
		player.save!(validate: false)

		assert player.authenticate("1234567")
	end
end
