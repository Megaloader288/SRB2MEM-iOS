#import <Foundation/Foundation.h>
#include <string.h>

static char docs_path[1024], bundle_path[1024];

const char *iOS_GetDocumentsPath(void)
{
	@autoreleasepool {
		NSArray *d = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
		strlcpy(docs_path, [[d objectAtIndex:0] fileSystemRepresentation], sizeof docs_path);
	}
	return docs_path;
}

const char *iOS_GetBundlePath(void)
{
	@autoreleasepool {
		strlcpy(bundle_path, [[[NSBundle mainBundle] resourcePath] fileSystemRepresentation], sizeof bundle_path);
	}
	return bundle_path;
}
