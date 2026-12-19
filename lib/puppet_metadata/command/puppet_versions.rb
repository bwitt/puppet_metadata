# frozen_string_literal: true

# Show the Puppet versions available for each operating system
class PuppetVersionsCommand < PuppetMetadata::BaseCommand
  HEADERS = ['OS', 'Release', 'Puppet AIO', 'OpenVox AIO', 'Distro Puppet', 'EOL'].freeze

  def self.parser(options)
    OptionParser.new do |opts|
      opts.set_program_name 'Show the Puppet versions available for each operating system'
      opts.on('--os OPERATINGSYSTEM', 'Only show the specific operating system') do |value|
        options[:os] = value
      end
    end
  end

  def run
    table = rows
    if table.empty?
      warn "No Puppet versions known for #{@options[:os]}"
      exit 1
    end

    table.unshift(HEADERS)
    widths = HEADERS.each_index.map { |i| table.map { |row| row[i].length }.max }
    table.each do |row|
      puts row.each_with_index.map { |cell, i| cell.ljust(widths[i]) }.join('  ').rstrip
    end

    return if @options[:os]

    compatible = PuppetMetadata::AIO::COMPATIBLE.group_by { |_os, base| base }
    compatible.each do |base, oses|
      puts ''
      puts "#{oses.map(&:first).join(', ')} use the #{base} AIO builds."
    end
  end

  private

  def rows
    names = @options[:os] ? [@options[:os]] : base_oses

    names.flat_map do |os|
      releases(os).filter_map do |release|
        puppet = aio_versions(PuppetMetadata::AIO::PUPPET_BUILDS, os, release)
        openvox = aio_versions(PuppetMetadata::AIO::OPENVOX_BUILDS, os, release)
        distro = PuppetMetadata::OperatingSystem.os_release_puppet_version(os, release)
        next if puppet.empty? && openvox.empty? && distro.nil?

        [os, release, puppet, openvox, distro.to_s, PuppetMetadata::OperatingSystem.eol_date(os, release).to_s]
      end
    end
  end

  def base_oses
    oses = PuppetMetadata::AIO::PUPPET_BUILDS.keys | PuppetMetadata::AIO::OPENVOX_BUILDS.keys |
           PuppetMetadata::OperatingSystem::EOL_DATES.keys
    (oses - PuppetMetadata::AIO::COMPATIBLE.keys).sort
  end

  # OSes that use another OS's builds only list their own known releases
  def releases(os)
    base = PuppetMetadata::AIO.find_base_os(os)
    known = PuppetMetadata::OperatingSystem::EOL_DATES.fetch(os, {}).keys
    built = PuppetMetadata::AIO::PUPPET_BUILDS.fetch(base, {}).keys | PuppetMetadata::AIO::OPENVOX_BUILDS.fetch(base, {}).keys
    candidates = (base == os || known.empty?) ? built | known : known
    candidates.select { |release| Gem::Version.correct?(release) }.sort_by { |release| Gem::Version.new(release) }
  end

  def aio_versions(builds, os, release)
    Array(builds.dig(PuppetMetadata::AIO.find_base_os(os), release)).join(', ')
  end
end
