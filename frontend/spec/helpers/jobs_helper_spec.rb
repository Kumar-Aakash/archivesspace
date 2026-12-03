# frozen_string_literal: true

require 'spec_helper'
require 'rails_helper'

describe JobsHelper do
  describe '#job_download_files' do
    def job_with(job_type, job_data)
      job = JSONModel(:job).from_hash({ uri: '/jobs/1', job_type: job_type })
      allow(job).to receive(:job).and_return(job_data)
      job
    end

    it 'pairs each file with the extension of its original filename' do
      job = job_with('import_job', { 'filenames' => ['ead.xml', 'data.CSV'] })

      expect(helper.job_download_files(job, [10, 11])).to eq([[10, '.xml'], [11, '.CSV']])
    end

    it 'gives no extension to a filename that has none' do
      job = job_with('import_job', { 'filenames' => ['myEAD', '.xml'] })

      expect(helper.job_download_files(job, [10, 11])).to eq([[10, nil], [11, nil]])
    end

    it 'gives no extension to files without a matching filename' do
      job = job_with('import_job', { 'filenames' => ['ead.xml'] })

      expect(helper.job_download_files(job, [10, 11])).to eq([[10, '.xml'], [11, nil]])
    end

    it 'uses the single filename of jobs that record one' do
      job = job_with('top_container_linker_job', { 'filename' => 'links.csv' })

      expect(helper.job_download_files(job, [3])).to eq([[3, '.csv']])
    end

    it 'gives no extension to jobs that record no filenames' do
      job = job_with('report_job', { 'format' => 'csv' })

      expect(helper.job_download_files(job, [5])).to eq([[5, nil]])
    end

    it 'hides the uploaded spreadsheet of a bulk import once its report exists' do
      job = job_with('bulk_import_job', { 'filename' => 'sheet.xlsx', 'format' => 'csv' })

      # the report must not inherit the spreadsheet's extension
      expect(helper.job_download_files(job, [1, 2])).to eq([[2, nil]])
    end

    it 'keeps the uploaded spreadsheet of a bulk import when it is the only file' do
      job = job_with('bulk_import_job', { 'filename' => 'sheet.xlsx', 'format' => 'csv' })

      expect(helper.job_download_files(job, [1])).to eq([[1, '.xlsx']])
    end
  end

  describe 'staff links behind a frontend proxy' do
    before do
      allow(AppConfig).to receive(:[]).and_call_original
      allow(AppConfig).to receive(:[]).with(:frontend_proxy_url).and_return('https://our.custom.domain/staff')
    end

    describe '#job_file_link' do
      it 'keeps the proxy path on the absolute file path stored by the indexer' do
        expect(helper.job_file_link('/jobs/15/file/16', 'ead.xml'))
          .to eq('/staff/jobs/15/file/16?ext=.xml')
      end

      it 'keeps a single proxy path when the configured URL already ends with a slash' do
        allow(AppConfig).to receive(:[]).with(:frontend_proxy_url).and_return('https://our.custom.domain/staff/')

        expect(helper.job_file_link('/jobs/15/file/16', 'ead.xml'))
          .to eq('/staff/jobs/15/file/16?ext=.xml')
      end

      it 'omits the extension query when the filename has none' do
        expect(helper.job_file_link('/jobs/15/file/16', 'myEAD'))
          .to eq('/staff/jobs/15/file/16')
      end

      it 'does not treat a leading-dot filename as an extension' do
        expect(helper.job_file_link('/jobs/15/file/16', '.xml'))
          .to eq('/staff/jobs/15/file/16')
      end

      it 'preserves the extension characters, including case' do
        expect(helper.job_file_link('/jobs/2/file/9', 'data.CSV'))
          .to eq('/staff/jobs/2/file/9?ext=.CSV')
      end

      it 'adds no prefix when the proxy URL has no path' do
        allow(AppConfig).to receive(:[]).with(:frontend_proxy_url).and_return('http://localhost:3000')

        expect(helper.job_file_link('/jobs/15/file/16', 'report.pdf'))
          .to eq('/jobs/15/file/16?ext=.pdf')
      end

      it 'adds no prefix for the default staff host' do
        allow(AppConfig).to receive(:[]).with(:frontend_proxy_url).and_return('http://localhost:8080')

        expect(helper.job_file_link('/jobs/15/file/16', 'ead.xml'))
          .to eq('/jobs/15/file/16?ext=.xml')
      end

      it 'leaves the host and port to the browser when the proxy URL has both' do
        allow(AppConfig).to receive(:[]).with(:frontend_proxy_url).and_return('https://ex.edu:8443/staff')

        expect(helper.job_file_link('/jobs/15/file/16', 'ead.xml'))
          .to eq('/staff/jobs/15/file/16?ext=.xml')
      end

      it 'omits the extension query when the filename is missing' do
        expect(helper.job_file_link('/jobs/15/file/16', nil))
          .to eq('/staff/jobs/15/file/16')
      end

      it 'omits the extension query when the indexed label is the file path itself' do
        expect(helper.job_file_link('/jobs/15/file/16', '/jobs/15/file/16'))
          .to eq('/staff/jobs/15/file/16')
      end

      it 'keeps every segment of a nested proxy path' do
        allow(AppConfig).to receive(:[]).with(:frontend_proxy_url).and_return('https://our.custom.domain/aspace/staff')

        expect(helper.job_file_link('/jobs/15/file/16', 'ead.xml'))
          .to eq('/aspace/staff/jobs/15/file/16?ext=.xml')
      end

      it 'accepts a file path that is already relative' do
        expect(helper.job_file_link('jobs/15/file/16', 'ead.xml'))
          .to eq('/staff/jobs/15/file/16?ext=.xml')
      end

      it 'keeps a full https value under the staff prefix' do
        link = helper.job_file_link('https://evil.example/x', 'a.xml')

        expect(link).to eq('/staff/https%3A//evil.example/x?ext=.xml')
        expect(link).not_to start_with('http')
        expect(link).not_to start_with('//')
      end

      it 'keeps a full https value on this host when there is no proxy path' do
        allow(AppConfig).to receive(:[]).with(:frontend_proxy_url).and_return('http://localhost:8080')

        link = helper.job_file_link('https://evil.example/x', 'a.xml')

        expect(link).to eq('/https%3A//evil.example/x?ext=.xml')
        expect(link).not_to start_with('//')
      end

      it 'keeps a protocol-relative value under the staff prefix' do
        link = helper.job_file_link('//evil.example/x', 'a.xml')

        expect(link).to eq('/staff/evil.example/x?ext=.xml')
        expect(link).not_to start_with('//')
      end

      it 'keeps a protocol-relative value on this host when there is no proxy path' do
        allow(AppConfig).to receive(:[]).with(:frontend_proxy_url).and_return('http://localhost:8080')

        link = helper.job_file_link('//evil.example/x', 'a.xml')

        expect(link).to eq('/evil.example/x?ext=.xml')
        expect(link).not_to start_with('//')
      end

      it 'percent-encodes spaces and reserved characters in the file path' do
        expect(helper.job_file_link('/jobs/15/file/my file&"id"', 'report.xml'))
          .to eq('/staff/jobs/15/file/my%20file%26%22id%22?ext=.xml')
      end
    end

    describe '#link_for_resource' do
      it 'keeps the proxy path and the tree fragment for a resource cited by a job' do
        expect(helper.link_for_resource('/repositories/2/resources/34'))
          .to eq('/staff/resources/34/edit#tree::resource_34')
      end

      it 'adds no prefix when the proxy URL has no path' do
        allow(AppConfig).to receive(:[]).with(:frontend_proxy_url).and_return('http://localhost:8080')

        expect(helper.link_for_resource('/repositories/2/resources/34'))
          .to eq('/resources/34/edit#tree::resource_34')
      end

      it 'keeps a proxy path that is already written with a trailing slash' do
        allow(AppConfig).to receive(:[]).with(:frontend_proxy_url).and_return('https://our.custom.domain/staff/')

        expect(helper.link_for_resource('/repositories/2/resources/34'))
          .to eq('/staff/resources/34/edit#tree::resource_34')
      end
    end
  end
end
