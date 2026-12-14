# frozen_string_literal: true

require_relative "test_helper"

class RaisingJudge
  def call(state:, questions:)
    raise "the judge should never be called during replay"
  end
end

class FixedNoulJudge
  def call(state:, questions:)
    questions.transform_values { { noul: 0.9, probabilities: {}, model: "fixed" } }
  end
end

class ReplayTest < Minitest::Test
  def test_replay_never_calls_the_judge
    Feelings.judge = Feelings::Judges::Stub.new("spam" => 0.9)
    tape = Feelings.record { Feelings("mail").like?("spam") }

    Feelings.judge = RaisingJudge.new
    result = Feelings.replay(tape) { Feelings("mail").like?("spam") }

    assert_equal true, result
  end

  def test_replay_raises_on_value_mismatch
    Feelings.judge = Feelings::Judges::Stub.new("spam" => 0.9)
    tape = Feelings.record { Feelings("mail").like?("spam") }

    Feelings.judge = RaisingJudge.new
    assert_raises(Feelings::ReplayMismatch) do
      Feelings.replay(tape) { Feelings("a different mail").like?("spam") }
    end
  end

  def test_replay_raises_on_leftover_entries
    Feelings.judge = Feelings::Judges::Stub.new("spam" => 0.9, "urgent" => 0.1)
    tape = Feelings.record do
      Feelings("mail").like?("spam")
      Feelings("mail").like?("urgent")
    end

    Feelings.judge = RaisingJudge.new
    assert_raises(Feelings::ReplayMismatch) do
      Feelings.replay(tape) { Feelings("mail").like?("spam") }
    end
  end

  def test_replay_from_json_never_calls_the_judge
    Feelings.judge = Feelings::Judges::Stub.new("spam" => 0.9)
    tape = Feelings.record { Feelings("mail").like?("spam") }
    restored = Feelings::Tape.from_json(tape.to_json)

    Feelings.judge = RaisingJudge.new
    result = Feelings.replay(restored) { Feelings("mail").like?("spam") }

    assert_equal true, result
  end

  def test_replay_from_json_with_hash_value_and_choice
    labels = { invitation: "an invitation to an event", sales_pitch: "someone selling something" }
    mail = { subject: "Party on Friday", from: "friend" }
    Feelings.judge = Feelings::Judges::Stub.new("spam" => 0.1, kinds: :invitation)
    tape = Feelings.record do
      Feelings(mail).like?("spam")
      Feelings(mail).most_like(labels)
    end
    restored = Feelings::Tape.from_json(tape.to_json)

    Feelings.judge = RaisingJudge.new
    result = Feelings.replay(restored) { [Feelings(mail).like?("spam"), Feelings(mail).most_like(labels)] }

    assert_equal [false, :invitation], result
  end

  def test_replay_from_json_with_structured_hash_description
    Feelings.load(fixture_path("shaped.yml"))
    Feelings.judge = FixedNoulJudge.new
    tape = Feelings.record { Feelings("mail").like?(:shaped) }
    restored = Feelings::Tape.from_json(tape.to_json)

    Feelings.judge = RaisingJudge.new
    result = Feelings.replay(restored) { Feelings("mail").like?(:shaped) }

    assert_equal true, result
  end

  def test_replay_from_json_raises_on_value_mismatch
    Feelings.judge = Feelings::Judges::Stub.new("spam" => 0.9)
    tape = Feelings.record { Feelings("mail").like?("spam") }
    restored = Feelings::Tape.from_json(tape.to_json)

    Feelings.judge = RaisingJudge.new
    assert_raises(Feelings::ReplayMismatch) do
      Feelings.replay(restored) { Feelings("a different mail").like?("spam") }
    end
  end
end
