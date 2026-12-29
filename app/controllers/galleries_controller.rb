class GalleriesController < ApplicationController
  include ViewCountable

  before_action :authenticate_user!, :except => [:index, :show]
  before_action :set_gallery, only: [:show, :edit, :update, :destroy]
  before_action -> { authorize! :create, Gallery }, only: [:new, :create]
  before_action -> { authorize! :update, @gallery }, only: [:edit, :update]
  before_action -> { authorize! :destroy, @gallery }, only: [:destroy]
  count_views :gallery

  before_action do
    @controller_name = t('activerecord.models.gallery')
    @title = t('activerecord.models.gallery')
    @meta_description = t(:meta_description_gallery)
  end

  # GET /galleries
  # GET /galleries.json
  def index
    @gallery_categories = GalleryCategory.where(enable: true).order(:id)

    if (params[:gallery_category_id])
      @gallery_category_id = params[:gallery_category_id].to_i
    else
      @gallery_category_id = @gallery_categories[0].id
    end

    @galleries = Gallery.where(enable: true, :gallery_category_id => @gallery_category_id).order(:id => 'desc').page(params[:page]).per(30)
    ensure_page_exists!(@galleries)

    if (params[:id])
      @gallery = Gallery.find(params[:id])
      ensure_visible!(@gallery)
    else
      @gallery = @galleries[0]
    end

    # 목록 페이지는 첫 사진의 제목을 쓰지 않고 카테고리 기준 제목을 사용 (상세 페이지와 제목 중복 방지)
    gallery_category = @gallery_categories.find { |c| c.id == @gallery_category_id }
    @title = [gallery_category&.title, t('activerecord.models.gallery')].compact.join(' - ')
    @meta_description = "#{gallery_category&.title} #{t(:meta_description_gallery)}".strip
    @meta_image = og_image_url_for(@gallery.photo) if @gallery&.photo.present?

    # 첫 번째 카테고리는 /galleries 와 같은 내용이므로 canonical 을 /galleries 로 통일
    if @gallery_category_id == @gallery_categories[0].id
      page = params[:page].to_i
      @meta_url = "#{t(:site_full_url)}#{galleries_path(page: (page if page > 1), locale: nil)}"
    end

    respond_to do |format|
      format.html # index.html.erb
      format.json { render :json => @galleries }
    end
  end

  # GET /galleries/1
  # GET /galleries/1.json
  def show
    ensure_visible!(@gallery)
    @gallery_categories = GalleryCategory.where(enable: true).order(:id)
    @gallery_category_id = @gallery.gallery_category_id
    @galleries = Gallery.where(enable: true, :gallery_category_id => @gallery_category_id).order(:id => 'desc').page(params[:page]).per(30)

    if @gallery
      @title = @gallery.title
      @meta_description = @gallery.content.presence || @gallery.title
      category_title = @gallery_categories.find { |c| c.id == @gallery_category_id }&.title
      @meta_description_more = t('ui.photo_description', title: [category_title, @gallery.title].compact.join(' - '), more: t(:meta_description_gallery))
      @meta_image = og_image_url_for(@gallery.photo) if @gallery.photo.present?
    end
  end

  # GET /galleries/new
  # GET /galleries/new.json
  def new
    @gallery = Gallery.new
    @gallery_categories = GalleryCategory.all
    if (params[:gallery_category_id])
      @gallery_category_id = params[:gallery_category_id]
    end

    respond_to do |format|
      format.html # new.html.erb
      format.json { render :json => @gallery }
    end
  end

  # GET /galleries/1/edit
  def edit
    @gallery_categories = GalleryCategory.all
    @gallery_category_id = @gallery.gallery_category.id
  end

  # POST /galleries
  # POST /galleries.json
  def create
    @gallery = Gallery.new(gallery_params)

    respond_to do |format|
      if @gallery.save
        format.html { redirect_to gallery_url(@gallery), :notice => @controller_name + t(:message_success_create) }
        format.json { render :json => @gallery, :status => :created, :location => @gallery }
      else
        format.html { render :action => "new", status: :unprocessable_content }
        format.json { render :json => @gallery.errors, :status => :unprocessable_content }
      end
    end
  end

  # PUT /galleries/1
  # PUT /galleries/1.json
  def update
    respond_to do |format|
      if @gallery.update(gallery_params)
        format.html { redirect_to gallery_url(@gallery), :notice => @controller_name + t(:message_success_update) }
        format.json { head :ok }
      else
        format.html { render :action => "edit", status: :unprocessable_content }
        format.json { render :json => @gallery.errors, :status => :unprocessable_content }
      end
    end
  end

  # DELETE /galleries/1
  # DELETE /galleries/1.json
  def destroy
    @gallery.destroy

    respond_to do |format|
      format.html { redirect_to galleries_url(:gallery_category_id => @gallery.gallery_category_id) }
      format.json { head :ok }
    end
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_gallery
    @gallery = Gallery.find(params[:id])
  end

  # Never trust parameters from the scary internet, only allow the white list through.
  def gallery_params
    params.require(:gallery).permit(:id, :gallery_category_id, :title, :photo, :photo_cache, :content, :location, :tag_list)
  end
end
