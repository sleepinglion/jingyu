class FaqsController < ApplicationController
  include ViewCountable

  before_action :authenticate_user!, :except => [:index,:show]
  before_action :set_faq, only: [:show]
  count_views :faq

  def initialize(*params)
    super(*params)
    @controller_name=t('activerecord.models.faq')
    @title=t('activerecord.models.faq')
    @meta_description=t(:meta_description_faq)
  end
  # GET /faqs
  # GET /faqs.json
  def index
    @categoryId=nil
    condition={enable: true}

    @faq_categories = FaqCategory.where(condition)

    if(params[:faq_category_id])
      @categoryId=params[:faq_category_id].to_i

      condition[:faq_category_id]=@categoryId
      @title = FaqCategory.find_by(id: @categoryId)&.title || @title
    end

    @faq_count = Faq.where(condition).count
    @faqs = Faq.where(condition).order('id desc').page(params[:page]).per(10)
    ensure_page_exists!(@faqs)

    respond_to do |format|
      format.html # _slide.html.erb
      format.json { render json: {:faqs=>@faqs} }
    end
  end

  # GET /faqs/1
  # GET /faqs/1.json
  def show
    ensure_visible!(@faq)
    @title = @faq.title
    # 질문과 답변을 함께 넣어 검색 결과 요약이 자연스럽게
    @meta_description = @faq.content.present? ? "Q. #{@faq.title} A. #{@faq.content.to_plain_text.squish}" : @faq.title
    @meta_description_more = t(:meta_description_faq)

    condition={enable: true}

    @faq_categories = FaqCategory.where(condition)

    @categoryId=@faq.faq_category_id
    condition[:faq_category_id]=@categoryId

    @faq_count = Faq.where(condition).count
    @faqs = Faq.where(:faq_category_id=>@categoryId).order('id desc').page(params[:page]).per(10)

    respond_to do |format|
      format.html # _slide.html.erb
      format.json { render json: @faq.content}
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_faq
      @faq = Faq.find(params[:id])
    end
end
