# YZ desteğiyle oluşturuldu (Claude, Anthropic). Ekip tarafından incelenecek ve değiştirilecek.
#
# BolumSonu: bir ülkeden sonra yeni bir ülkeye gidebilmek için çözülen "bölüm sonu öğrenme soruları".
# Sorular o ülkenin ve oyuncunun gezdiği miras alanlarının sorularından seçilir (ContentDB.gate_quiz);
# her sorudan sonra doğru cevap ve açıklama gösterilir. Geçme oranı settings.json → question_rules.
class_name BolumSonu
extends RefCounted


## Bölüm sonu sorularını sorar. Geçerse true döner (ödül verilir, GameState.pass_gate çağrılır).
static func run(host: Node, country: String) -> bool:
	var name := ContentDB.country_name(country)
	var questions := ContentDB.gate_quiz(country)
	if questions.is_empty():
		GameState.pass_gate(country)
		return true
	var need := ceili(questions.size() * float(ContentDB.question_rule("gate_pass_ratio")) - 0.001)
	var res: Dictionary = await QuizPanel.run(host, "Bölüm Sonu: " + name, questions, "ogrenme", "bolum_sonu:" + country,
		"%s yolculuğunu tamamlamak ve yeni bir ülkeye gidebilmek için %d sorudan en az %d tanesini doğru cevaplamalısın. Sorular bu ülkede gördüğün yerlerden. Her sorudan sonra doğru cevabı ve açıklamasını göreceksin." % [name, questions.size(), need])
	var ok := int(res["dogru"]) >= need
	if ok:
		var pts := int(ContentDB.question_rule("gate_points"))
		var money := int(ContentDB.question_rule("gate_money"))
		GameState.pass_gate(country)
		GameState.add_score(str(ContentDB.heritage_rule("score_key")), pts)
		GameState.add_money(money)
		SaveManager.save_game()
		await QuizPanel.message(host, "Bölüm tamamlandı!",
			"%d / %d doğru. %s bölümünü geçtin!\n\nÖdül: +%d bilgi puanı, +%d %s.\nArtık yeni bir ülkeye yolculuk planlayabilirsin." % [res["dogru"], res["toplam"], name, pts, money, ContentDB.setting("currency")])
	else:
		SaveManager.save_game()
	return ok
