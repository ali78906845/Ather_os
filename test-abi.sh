#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

mkdir -p target/host-tests

cat <<'EOF' > target/host-tests/boot_proto_check.rs
#[repr(i64)]
#[derive(Debug, PartialEq, Eq)]
enum Status {
    Ok = 0,
    InvalidArg = -1,
    BadAlignment = -2,
    Overlap = -3,
}

const BOOT_MAGIC: u64 = 0x4145_5448_4552_4230;
const PAGE_SIZE: u64 = 4096;

#[derive(Clone, Copy)]
struct Region {
    phys_start: u64,
    page_count: u64,
}

fn check_regions(magic: u64, regions: &[Region]) -> Result<(), Status> {
    if magic != BOOT_MAGIC || regions.is_empty() || regions.len() > 4096 {
        return Err(Status::InvalidArg);
    }
    for (i, r) in regions.iter().enumerate() {
        if r.page_count == 0 {
            return Err(Status::InvalidArg);
        }
        if r.phys_start % PAGE_SIZE != 0 {
            return Err(Status::BadAlignment);
        }
        let len = r.page_count.checked_mul(PAGE_SIZE).ok_or(Status::InvalidArg)?;
        let end = r.phys_start.checked_add(len).ok_or(Status::InvalidArg)?;
        for prev in &regions[..i] {
            let p_len = prev.page_count.checked_mul(PAGE_SIZE).ok_or(Status::InvalidArg)?;
            let p_end = prev.phys_start.checked_add(p_len).ok_or(Status::InvalidArg)?;
            if r.phys_start < p_end && prev.phys_start < end {
                return Err(Status::Overlap);
            }
        }
    }
    Ok(())
}

fn main() {
    assert_eq!(check_regions(0, &[]), Err(Status::InvalidArg));
    assert_eq!(
        check_regions(BOOT_MAGIC, &[Region { phys_start: 0x1001, page_count: 1 }]),
        Err(Status::BadAlignment)
    );
    assert_eq!(
        check_regions(
            BOOT_MAGIC,
            &[
                Region { phys_start: 0x10000, page_count: 4 },
                Region { phys_start: 0x12000, page_count: 2 },
            ]
        ),
        Err(Status::Overlap)
    );
    assert_eq!(
        check_regions(
            BOOT_MAGIC,
            &[
                Region { phys_start: 0x10000, page_count: 4 },
                Region { phys_start: 0x14000, page_count: 4 },
            ]
        ),
        Ok(())
    );
    println!("PASS: boot_proto negative & boundary checks");
}
EOF

rustc -O target/host-tests/boot_proto_check.rs -o target/host-tests/boot_proto_check
./target/host-tests/boot_proto_check
