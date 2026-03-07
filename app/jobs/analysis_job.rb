class AnalysisJob < ApplicationJob
  queue_as :analysis

  retry_on VerdictService::VerdictError, wait: 10.seconds, attempts: 2

  def perform(analysis_id)
    analysis = Analysis.find(analysis_id)
    return if analysis.status == "failed"

    analysis.update!(status: "analyzing")

    result = VerdictService.new(analysis).call

    analysis.update!(
      verdict: result[:verdict],
      verdict_color: result[:verdict_color],
      explanation: result[:explanation],
      status: "complete"
    )
  rescue VerdictService::VerdictError => e
    analysis.update!(status: "failed", explanation: "Verdict failed: #{e.message}")
    raise e
  end
end
