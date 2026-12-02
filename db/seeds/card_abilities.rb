
abilities = {
  damage_technique: Ability.find_by!(code: "damage_technique"),
  draw_cards: Ability.find_by!(code: "draw_cards"),
  headquarters_defender: Ability.find_by!(code: "headquarters_defender"),
  technique_defender: Ability.find_by!(code: "technique_defender")
}

# Удаляем прежнее назначение «Защитника штаба» у M4A3E8.
# Остальные способности карты не затрагиваются.
m4a3e8 = Card.find_by!(code: "usa_m4a3e8")
CardAbility.where(
  card: m4a3e8,
  ability: abilities[:headquarters_defender]
).destroy_all

card_abilities = [
  { card_code: "germany_postril", ability: abilities[:damage_technique], parameters: { damage: 4 } },
  { card_code: "germany_shifruvanny", ability: abilities[:draw_cards], parameters: { count: 2 } },
  { card_code: "usa_lend_liz", ability: abilities[:draw_cards], parameters: { count: 1 } },
  { card_code: "usa_vognevij_nalit", ability: abilities[:damage_technique], parameters: { damage: 2 } },
  { card_code: "ussr_zalp_katyushi", ability: abilities[:damage_technique], parameters: { damage: 3 } },
  { card_code: "ussr_popovnena", ability: abilities[:draw_cards], parameters: { count: 1 } },
  { card_code: "germany_pz_iv_ausf", ability: abilities[:headquarters_defender], parameters: {} },
  { card_code: "usa_m4a3e2", ability: abilities[:headquarters_defender], parameters: {} },
  { card_code: "ussr_t_34", ability: abilities[:headquarters_defender], parameters: {} },
  { card_code: "germany_pz_i", ability: abilities[:technique_defender], parameters: {} },
  { card_code: "usa_t_1", ability: abilities[:technique_defender], parameters: {} },
  { card_code: "ussr_t_26", ability: abilities[:technique_defender], parameters: {} }
]

card_abilities.each do |attributes|
  card = Card.find_by!(code: attributes[:card_code])
  card_ability = CardAbility.find_or_initialize_by(card: card, ability: attributes[:ability])
  card_ability.parameters = attributes[:parameters]
  card_ability.save!
end
