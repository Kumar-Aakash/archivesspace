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

  # Absolute staff URL for a background-job output file. The indexer stores the
  # route with a leading slash ("/jobs/:id/file/:file"); the extension query is
  # what JobsController#download_file uses to name the download.
  def job_file_link(path, filename)
    extension = File.extname(filename.to_s)
    query = extension.blank? ? nil : "?ext=#{extension}"
    absolute_staff_url(path, query)
  end

  def link_for_resource(uri)
    id = JSONModel(:resource).id_for(uri)
    absolute_staff_url("resources/#{id}/edit#tree::resource_#{id}")
  end

  private

  # AppConfig[:frontend_proxy_url] is documented without a trailing slash, and
  # job file paths from the indexer start with "/". URI.join drops the proxy
  # path in both cases: an absolute reference replaces the base path, and a
  # relative reference replaces the last segment of a base that does not end
  # in "/". Force a trailing slash on the base and a relative reference so the
  # path (for example "/staff") is kept.
  def absolute_staff_url(path, query = nil)
    base = "#{AppConfig[:frontend_proxy_url].to_s.sub(%r{/+\z}, '')}/"
    relative = path.to_s.sub(%r{\A/+}, '')
    uri = query.nil? || query.empty? ? URI.join(base, relative) : URI.join(base, relative, query)
    uri.to_s
  end
end
