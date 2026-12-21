# 상세 페이지 조회수. 각 모델의 count 컬럼을 1씩 올린다
#
#   count_views :blog   # show 화면에서 @blog 의 조회수를 센다
#
# 같은 IP 는 글마다 하루에 한 번만 세고, 검색로봇과 관리자는 세지 않는다
module ViewCountable
  extend ActiveSupport::Concern

  VIEW_COUNT_INTERVAL = 1.day
  BOT_USER_AGENT = /bot|crawl|spider|slurp|yeti|daumoa|daum\/|scrap|facebookexternalhit|preview|monitor|curl|wget|python|headless/i

  class_methods do
    def count_views(name)
      after_action(only: :show) { count_view(instance_variable_get("@#{name}")) }
    end
  end

  private

  def count_view(record)
    return unless request.get? && response.ok? && response.media_type == "text/html"
    return if request.user_agent.blank? || request.user_agent.match?(BOT_USER_AGENT)
    return if request.headers["Sec-Purpose"].to_s.include?("prefetch")
    return if admin_signed_in?
    return unless first_view_today?(record)

    # updated_at 은 그대로 둔다 (sitemap lastmod 에 영향 없음)
    record.class.update_counters(record.id, count: 1)
  end

  def first_view_today?(record)
    visitor = Digest::SHA256.hexdigest(request.remote_ip.to_s)
    Rails.cache.write("view_count/#{record.class.name}/#{record.id}/#{visitor}", true,
                      expires_in: VIEW_COUNT_INTERVAL, unless_exist: true)
  end
end
