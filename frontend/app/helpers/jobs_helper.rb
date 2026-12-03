module JobsHelper
  def file_label(job_type)
    if job_type == "print_to_pdf_job"
      I18n.t("actions.download_pdf")
    elsif job_type == "report_job"
      I18n.t("actions.download_report")
    elsif job_type == "bulk_import_job"
      I18n.t("actions.download_bulk_import_report")
    else
      "File"
    end
  end

  def job_download_files(job, file_ids)
    filenames = (job.job['filenames'] || [job.job['filename']]).compact.dup

    files = file_ids.map do |file_id|
      ext = File.extname(filenames.shift.to_s)
      [file_id, ext.blank? ? nil : ext]
    end

    # Bulk import lists its uploaded spreadsheet first and report second;
    # only the report is offered for download.
    files.shift if job['job_type'] == 'bulk_import_job' && files.length == 2

    files
  end

  def badge_class_for_status(status)
    if status === "running"
      "badge badge-info"
    elsif status === "completed"
      "text-success"
    elsif status === "queued"
      "badge badge-warning"
    elsif status === "failed"
      "badge badge-important"
    elsif status === "canceled"
      "text-error"
    else
      ""
    end
  end

  def is_global_record?(json_model)
    json_model.match?(/agent|location|subject/)
  end

  # Root-relative staff path for a background-job output file. The indexer
  # stores "/jobs/:id/file/:file". The extension query is what
  # JobsController#download_file uses to name the download.
  def job_file_link(path, filename)
    extension = File.extname(filename.to_s)
    query = extension.blank? ? nil : "ext=#{ERB::Util.url_encode(extension)}"
    staff_path(path, query)
  end

  def link_for_resource(uri)
    id = JSONModel(:resource).id_for(uri)
    staff_path("/resources/#{id}/edit", nil, "tree::resource_#{id}")
  end

  private

  # Same prefix the staff routes and the job show page use. It is derived from
  # AppConfig[:frontend_proxy_url]. The result is always a root-relative path
  # on the host the browser is already using. Leading slashes are removed so a
  # stored "https://..." or "//host/..." value cannot leave this host, and each
  # segment is percent-encoded.
  def staff_path(path, query = nil, fragment = nil)
    prefix = AppConfig[:frontend_proxy_prefix].to_s.sub(%r{/+\z}, '')
    segments = path.to_s.sub(%r{\A/+}, '').split('/', -1)
    encoded = segments.map { |segment| ERB::Util.url_encode(segment) }.join('/')
    href = "#{prefix}/#{encoded}"
    href = "#{href}?#{query}" if query && !query.empty?
    href = "#{href}##{fragment}" if fragment && !fragment.empty?
    href
  end
end
