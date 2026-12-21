module ApplicationHelper
  # 태그를 뺀 일반 텍스트. Rails 8.1 의 strip_tags 는 따옴표까지 &#39; 로 바꿔서 돌려주므로 원래 글자로 되돌린다
  # html_safe 가 아니므로 출력할 때 이스케이프된다
  def plain_text(html)
    CGI.unescapeHTML(strip_tags(html.to_s).to_str)
  end

  def link_to_home
    link_to('홈', root_path, :title => '홈으로')
  end

  def manage_width(model)
    if can?(:delete, model) && can?(:update, model)
      return 'style="width:150px;"'
    else
      return 'style="width:90px"'
    end
  end

  def flagToString(flag, no_html = false)
    if no_html
      if flag
        return t(:flag_true)
      else
        return t(:flag_false)
      end
    else
      if flag
        return '<span class="flag_true">' + t(:flag_true) + '</span>'
      else
        return '<span class="flag_false">' + t(:flag_false) + '</span>'
      end
    end
  end

  def actionNameChange(action_name)
    case action_name
    when 'index'
      return t(:action_index)
    when 'new'
      return t(:action_new)
    when 'edit'
      return t(:action_edit)
    when 'show'
      return t(:action_show)
    else
    end
  end

  def manage_width(model)
    if can?(:delete, model) && can?(:update, model)
      return 'style=width:170px;'
    else
      return 'style=width:90px'
    end
  end

  def get_dt_format(date)
    return I18n.l date, :format => :long
  end


  def userName(gg,length=false)
    if length
      if gg.user
        return gg.user.nickname
      else
        return gg.name
      end
    else
      if gg.user
        return gg.user.nickname
      else
        return gg.name
      end
    end
  end
end
