//------------------------------------------------------------------------------
// Desc: DirectShow utilities
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------
#pragma once
#include <streams.h>
#define AUTOLOCK_IS_KNOWN
#include "VclAnalogs.h"

gsBSTR WideSprintf(const gsBSTR Format, ...);

gsBSTR PrintMediaType(const AM_MEDIA_TYPE *pmtIn);