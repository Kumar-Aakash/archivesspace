# frozen_string_literal: true

require 'spec_helper'
require 'rails_helper'

describe 'jobs/_job_data_cell.html.erb', type: :view do
  before do
    allow(AppConfig).to receive(:[]).and_call_original
    allow(AppConfig).to receive(:[]).with(:frontend_proxy_url).and_return('https://our.custom.domain/staff')
  end

  it 'escapes a path and a filename in the rendered markup' do
    filename = 'weird <name> & "file".xml'
    render partial: 'jobs/job_data_cell', locals: {
      record: {
        'job_type' => 'import_job',
        'job_data' => ["input_file --- #{filename}"],
        'files' => ['/jobs/15/file/my file&"id"']
      }
    }

    expect(rendered).to include('href="/staff/jobs/15/file/my%20file%26%22id%22?ext=.xml"')
    expect(rendered).to include('weird &lt;name&gt; &amp; &quot;file&quot;.xml')
    expect(rendered).not_to include('href="https://')
    expect(rendered).not_to include('href="//')
    expect(rendered).not_to include('<name>')
  end
end
