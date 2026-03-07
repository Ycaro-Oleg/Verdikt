class AnalysisJob < ApplicationJob
  queue_as :analysis

  def perform(analysis_id)
    # Placeholder — VerdictService will be implemented in Batch 3
    analysis = Analysis.find(analysis_id)
    analysis.update!(status: "complete") unless analysis.status == "failed"
  end
end
