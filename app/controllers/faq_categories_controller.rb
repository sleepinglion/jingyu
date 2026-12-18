# 카테고리는 FAQ 목록에서 보여주므로 별도 화면 없이 FAQ 로 이동
class FaqCategoriesController < ApplicationController
  def index
    redirect_to faqs_path, status: :moved_permanently
  end

  def show
    faq_category = FaqCategory.find(params[:id])
    redirect_to faqs_path(faq_category_id: faq_category.id), status: :moved_permanently
  end
end
