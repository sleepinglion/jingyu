class NoticesController < ApplicationController
  include ViewCountable

  before_action :authenticate_user!, :except => [:index,:show]
  before_action :set_notice, only: [:show, :edit, :update, :destroy]
  before_action -> { authorize! :create, Notice }, only: [:new, :create]
  before_action -> { authorize! :update, @notice }, only: [:edit, :update]
  before_action -> { authorize! :destroy, @notice }, only: [:destroy]
  count_views :notice

  # GET /notices
  # GET /notices.json
  def index
    @title = t('activerecord.models.notice')
    @meta_description = t(:meta_description_notice)
    @notices = Notice.where(enable: true).order(:id=>'desc').page(params[:page]).per(15)
    ensure_page_exists!(@notices)
  end

  # GET /notices/1
  # GET /notices/1.json
  def show
    ensure_visible!(@notice)
    @title = @notice.title
    @meta_description = @notice.content.presence || t(:meta_description)
    @meta_description_more = t(:meta_description)
    @meta_type = 'article'
    @meta_published_at = @notice.created_at
    @meta_modified_at = @notice.updated_at
  end

  # GET /notices/new
  def new
    @notice = Notice.new
  end

  # GET /notices/1/edit
  def edit
  end

  # POST /notices
  # POST /notices.json
  def create
    @notice = Notice.new(notice_params)
    @notice.user_id=current_user.id

    respond_to do |format|
      if @notice.save
        format.html { redirect_to @notice, notice: @controller_name +t(:message_success_create)}
        format.json { render action: 'show', status: :created, location: @notice }
      else
        format.html { render action: 'new', status: :unprocessable_content }
        format.json { render json: @notice.errors, status: :unprocessable_content }
      end
    end
  end

  # PATCH/PUT /notices/1
  # PATCH/PUT /notices/1.json
  def update
    respond_to do |format|
      if @notice.update(notice_params)
        format.html { redirect_to @notice, notice: @controller_name +t(:message_success_update)}
        format.json { head :no_content }
      else
        format.html { render action: 'edit', status: :unprocessable_content }
        format.json { render json: @notice.errors, status: :unprocessable_content }
      end
    end
  end

  # DELETE /notices/1
  # DELETE /notices/1.json
  def destroy
    @notice.destroy

    respond_to do |format|
      format.html { redirect_to notices_url }
      format.json { head :no_content }
    end
  end

  private
  # Use callbacks to share common setup or constraints between actions.
  def set_notice
    @notice = Notice.find(params[:id])
  end

  # Never trust parameters from the scary internet, only allow the white list through.
  def notice_params
    params.require(:notice).permit(:title, :content)
  end
end
