class StockAnalysesController < ApplicationController
  def create
    snapshot = current_user.stock_snapshots.last
    return redirect_to stock_snapshots_path, alert: "No stocks to analyze yet" if snapshot.nil?

    latest = snapshot.stock_analyses.last
    return redirect_to stock_snapshots_path if latest&.in_progress?

    analysis = StockAnalysis.new(stock_snapshot: snapshot, sections: selected_sections)
    if analysis.save
      StockAnalysisJob.perform_later(analysis)
      redirect_to stock_snapshots_path
    else
      render partial: "stock_analyses/card", status: :unprocessable_entity,
             locals: { analysis: latest, error: analysis.errors.full_messages.to_sentence }
    end
  end

  private

  def selected_sections
    Array(params.permit(sections: [])[:sections]).compact_blank.uniq
  end
end
