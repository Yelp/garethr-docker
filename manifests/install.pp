# == Class: docker
#
# Module to install an up-to-date version of Docker from a package repository.
# This module currently works only on Debian, Red Hat
# and Archlinux based distributions.
#
class docker::install {
  validate_string($docker::version)
  validate_re($facts['os']['family'], '^(Debian|RedHat|Archlinux)$', 'This module only works on Debian, Red Hat and Archlinux based systems.')
  validate_string($facts['kernelrelease'])
  validate_bool($docker::use_upstream_package_source)

  ensure_packages($docker::prerequired_packages)

  case $facts['os']['family'] {
    'Debian': {
      if $docker::manage_package {
        Package['apt-transport-https'] -> Package['docker']
      }

      if ($docker::use_upstream_package_source) {
        include apt
        apt::source { 'docker':
          location          => $docker::package_source_location,
          release           => 'docker',
          repos             => 'main',
          required_packages => 'debian-keyring debian-archive-keyring',
          key               => '36A1D7869245C8950F966E92D8576A8BA88D21E9',
          key_source        => 'https://get.docker.io/gpg',
          pin               => '10',
          include_src       => false,
        }
        if $docker::manage_package {
          Apt::Source['docker'] -> Package['docker']
        }
      } else {
        if $docker::version and $docker::ensure != 'absent' {
          $ensure = $docker::version
        } else {
          $ensure = $docker::ensure
        }
      }

      if $facts['os']['name'] == 'Ubuntu' {
        case $facts['os']['release']['full'] {
          # On Ubuntu 12.04 (precise) install the backported 13.10 (saucy) kernel
          '12.04': { $kernelpackage = [
                                        'linux-image-generic-lts-trusty',
                                        'linux-headers-generic-lts-trusty'
                                      ]
          }
          # determine the package name for 'linux-image-extra-$(uname -r)' based
          # on the kernelrelease fact
          default: { $kernelpackage = "linux-image-extra-${facts['kernelrelease']}" }
        }
        $manage_kernel = $docker::manage_kernel
      } else {
        # Debian does not need extra kernel packages
        $manage_kernel = false
      }
    }
    'RedHat': {
      if $facts['os']['name'] == 'Amazon' {
        if versioncmp($facts['os']['release']['full'], '3.10.37-47.135') < 0 {
          fail('Docker needs Amazon version to be at least 3.10.37-47.135.')
        }
      }
      elsif versioncmp($facts['os']['release']['full'], '6.5') < 0 {
        fail('Docker needs RedHat/CentOS version to be at least 6.5.')
      }

      $manage_kernel = false

      if ($facts['os']['name'] != 'Amazon') and ($facts['os']['name'] != 'Fedora') {
        if ($docker::use_upstream_package_source) {
          include 'epel'
          if $docker::manage_package {
            Class['epel'] -> Package['docker']
          }
        }
      }
    }
    'Archlinux': {
      $manage_kernel = false

      if $docker::version {
        notify { 'docker::version unsupported on Archlinux':
          message => 'Versions other than latest are not supported on Arch Linux. This setting will be ignored.'
        }
      }
    }
    default: {
      fail("module not supported on ${facts['os']['family']}")
    }
  }

  if $manage_kernel {
    package { $kernelpackage:
      ensure => present,
    }
    if $docker::manage_package {
      Package[$kernelpackage] -> Package['docker']
    }
  }

  if $docker::version {
    $dockerpackage = "${docker::package_name}-${docker::version}"
  } else {
    $dockerpackage = $docker::package_name
  }

  if $docker::manage_package {
    package { 'docker':
      ensure => $docker::ensure,
      name   => $dockerpackage,
    }
  }

  # Wrapper used by docker::image to ensure images are up to date
  file { '/usr/bin/update_docker_image.sh':
    owner  => 'root',
    group  => 'root',
    mode   => '0555',
    source => 'puppet:///modules/docker/update_docker_image.sh',
  }

}
